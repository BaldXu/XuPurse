import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:http/http.dart' as http;

import 'ai_types.dart';

/// 客户端标识：OpenCode Go 要求客户端使用自己的 User-Agent，
/// 而不是通用 SDK / HTTP 库的名字。
const String kAiClientUserAgent = 'XuPurse/2.0';

/// 生成 `x-opencode-session` 用的会话 ID（`ses_...`）。
String newAiSessionId() {
  final ts = DateTime.now().microsecondsSinceEpoch.toRadixString(36);
  final rnd = Random().nextInt(0x7fffffff).toRadixString(36).padLeft(6, '0');
  return 'ses_xp_${ts}_$rnd';
}

/// 把任意对话 id 规范成一个稳定的会话 id（同一对话的所有请求复用）。
String openCodeSessionIdForConversation(String conversationId) {
  final safe = conversationId.replaceAll(RegExp(r'[^A-Za-z0-9_.-]'), '_');
  return 'ses_xupurse_${safe.isEmpty ? 'conv' : safe}';
}

/// 是否 OpenCode（Console / Go）端点：`opencode.ai` 及其子域。
bool isOpenCodeEndpoint(String baseUrl) {
  final uri = Uri.tryParse(baseUrl.trim());
  if (uri == null) return false;
  final host = uri.host.toLowerCase();
  return host == 'opencode.ai' || host.endsWith('.opencode.ai');
}

/// OpenCode Go 强制每个请求带会话头（同一对话保持稳定）；Console 也用同一
/// 头做会话路由与 prompt 缓存。非 OpenCode 端点返回空 map。
Map<String, String> openCodeRequestHeaders(String baseUrl, String sessionId) {
  if (!isOpenCodeEndpoint(baseUrl)) return const {};
  return {
    'x-opencode-session': sessionId,
    'User-Agent': kAiClientUserAgent,
  };
}

/// 拼接 Base URL 与端点路径（去掉 baseUrl 尾部斜杠）。
Uri joinAiUrl(String baseUrl, String path) {
  var base = baseUrl.trim();
  while (base.endsWith('/')) {
    base = base.substring(0, base.length - 1);
  }
  return Uri.parse('$base$path');
}

/// SSE 帧（空行分隔）。
class SseFrame {
  const SseFrame({this.event, required this.data});

  final String? event;
  final String data;
}

/// 通用 SSE 解析：只关心 event / data 字段，忽略注释与其它字段。
Stream<SseFrame> parseSse(Stream<List<int>> bytes) async* {
  final lines = utf8.decoder.bind(bytes).transform(const LineSplitter());
  String? event;
  final data = <String>[];
  await for (final line in lines) {
    if (line.isEmpty) {
      if (data.isNotEmpty || event != null) {
        yield SseFrame(event: event, data: data.join('\n'));
      }
      event = null;
      data.clear();
      continue;
    }
    if (line.startsWith(':')) continue;
    final idx = line.indexOf(':');
    final field = idx < 0 ? line : line.substring(0, idx);
    var value = idx < 0 ? '' : line.substring(idx + 1);
    if (value.startsWith(' ')) value = value.substring(1);
    if (field == 'event') {
      event = value;
    } else if (field == 'data') {
      data.add(value);
    }
  }
  if (data.isNotEmpty || event != null) {
    yield SseFrame(event: event, data: data.join('\n'));
  }
}

Map<String, dynamic>? decodeJsonMap(String text) {
  try {
    final v = jsonDecode(text);
    if (v is Map<String, dynamic>) return v;
    if (v is Map) return v.cast<String, dynamic>();
  } catch (_) {
    // 非 JSON，忽略。
  }
  return null;
}

/// 发一个 POST 请求，返回原始流式响应（调用方负责读 body）。
Future<http.StreamedResponse> sendAiPost(
  http.Client client,
  Uri url,
  Map<String, String> headers,
  Map<String, dynamic> body,
  Duration timeout,
) async {
  final req = http.Request('POST', url)
    ..headers.addAll(headers)
    ..headers.putIfAbsent('Content-Type', () => 'application/json')
    ..body = jsonEncode(body);
  try {
    return await client.send(req).timeout(timeout);
  } on TimeoutException {
    throw const AiApiException('请求超时', kind: AiApiErrorKind.timeout);
  } on http.ClientException catch (e) {
    throw AiApiException(
      '网络请求失败：${e.message}',
      kind: AiApiErrorKind.network,
    );
  } catch (e) {
    throw AiApiException('网络请求失败：$e', kind: AiApiErrorKind.network);
  }
}

/// 读取非流式响应体（带超时）。
Future<String> readAiBody(
  http.StreamedResponse resp,
  Duration timeout,
) async {
  try {
    return await resp.stream.bytesToString().timeout(timeout);
  } on TimeoutException {
    throw const AiApiException('读取响应超时', kind: AiApiErrorKind.timeout);
  }
}

/// 把 HTTP 响应错误分类成 AiApiException。
AiApiException aiApiExceptionFromResponse(int status, String body) {
  final detail = _extractErrorMessage(body);
  final message = detail.isEmpty ? 'HTTP $status' : detail;
  final AiApiErrorKind kind;
  if (status == 401 || status == 403) {
    kind = AiApiErrorKind.auth;
  } else if (status == 429) {
    kind = AiApiErrorKind.rateLimit;
  } else if (status >= 500) {
    kind = AiApiErrorKind.server;
  } else if (status == 400 || status == 404 || status == 409 || status == 422) {
    kind = _looksUnsupportedFeature('$message $body')
        ? AiApiErrorKind.unsupportedFeature
        : AiApiErrorKind.invalidRequest;
  } else {
    kind = AiApiErrorKind.unknown;
  }
  return AiApiException(
    'API $status：$message',
    statusCode: status,
    kind: kind,
    body: body.length > 2000 ? body.substring(0, 2000) : body,
  );
}

/// 流内错误（SSE data 里的 error 对象）。
AiApiException aiApiExceptionFromMessage(String message) {
  final kind = _looksUnsupportedFeature(message)
      ? AiApiErrorKind.unsupportedFeature
      : AiApiErrorKind.invalidRequest;
  return AiApiException(message, kind: kind);
}

/// 临时判断「服务商是否拒绝了某项功能」；只用于错误分类与重测提示，
/// 不用于能力判定（能力判定必须有一次成功/未观测的完整结果）。
bool _looksUnsupportedFeature(String text) {
  final lower = text.toLowerCase();
  const keywords = [
    'not support',
    'unsupported',
    'does not support',
    "doesn't support",
    'unknown field',
    'unrecognized',
    'unexpected parameter',
    'unexpected keyword',
    'extra inputs',
    'unknown parameter',
    'not implemented',
    'invalid schema',
    'invalid parameter',
  ];
  for (final k in keywords) {
    if (lower.contains(k)) return true;
  }
  return false;
}

String _extractErrorMessage(String body) {
  final json = decodeJsonMap(body);
  if (json != null) {
    final err = json['error'];
    if (err is String) return err;
    if (err is Map) {
      final msg = err['message'] ?? err['msg'] ?? err['type'];
      if (msg is String && msg.trim().isNotEmpty) return msg.trim();
    }
    final msg = json['message'];
    if (msg is String && msg.trim().isNotEmpty) return msg.trim();
  }
  final t = body.trim();
  if (t.isEmpty) return '';
  return t.length > 300 ? t.substring(0, 300) : t;
}

String extractAiErrorMessage(String body) => _extractErrorMessage(body);
