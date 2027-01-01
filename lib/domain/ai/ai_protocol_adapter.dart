import 'ai_types.dart';

/// 协议适配器：把中立请求翻译成具体服务商的 API，并把响应/SSE 翻译回
/// 中立事件。每个适配器只负责协议差异，不含业务逻辑。
abstract class AiProtocolAdapter {
  /// 是否支持显式「思考模式」参数。
  bool get supportsThinkingParam;

  /// 是否支持图片/文件输入（用于能力检测的探针判定）。
  bool get supportsFileInput;

  /// 是否支持原生 JSON 输出参数（response_format 等）。
  bool get supportsNativeJsonMode;

  /// 是否支持工具调用字段。
  bool get supportsTools;

  /// 执行一次请求；无论 stream 真假都通过事件流返回。
  Stream<AiStreamEvent> run(AiRequest request);
}
