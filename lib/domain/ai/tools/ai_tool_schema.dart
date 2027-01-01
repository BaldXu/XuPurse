/// 通用 JSON Schema 子集校验（工具参数进入执行器前的第一道校验）。
///
/// 支持：object / string / integer / number / boolean / array、properties、
/// required、additionalProperties、enum、minimum / maximum、minItems /
/// maxItems、maxLength、items 递归。
String? validateAiToolArgs(Map<String, dynamic> schema, Object? args) {
  if (schema['type'] == 'object' || schema['properties'] != null) {
    if (args is! Map) return '参数必须是 JSON 对象';
    return _validateObject(schema, args, '');
  }
  return _validateValue(schema, args, '');
}

String? _validateObject(
  Map<dynamic, dynamic> schema,
  Map<dynamic, dynamic> args,
  String prefix,
) {
  final props = schema['properties'];
  final required = schema['required'];
  if (required is List) {
    for (final r in required) {
      if (r is String && !args.containsKey(r)) {
        return '缺少必填参数 "${prefix.isEmpty ? r : '$prefix.$r'}"';
      }
    }
  }
  if (props is Map) {
    for (final entry in props.entries) {
      final key = entry.key.toString();
      if (!args.containsKey(key)) continue;
      final path = prefix.isEmpty ? key : '$prefix.$key';
      final err = _validateValue(entry.value, args[key], path);
      if (err != null) return err;
    }
    if (schema['additionalProperties'] == false) {
      for (final k in args.keys) {
        if (!props.containsKey(k)) return '不支持的参数 "$k"';
      }
    }
  }
  return null;
}

String? _validateValue(dynamic rawSchema, dynamic value, String path) {
  if (rawSchema is! Map) return null;
  final type = rawSchema['type'];
  if (type == 'object') {
    if (value is! Map) return '参数 "$path" 应为对象';
    return _validateObject(rawSchema, value, path);
  }
  if (type == 'array') {
    if (value is! List) return '参数 "$path" 应为数组';
    final minItems = rawSchema['minItems'];
    final maxItems = rawSchema['maxItems'];
    if (minItems is int && value.length < minItems) {
      return '参数 "$path" 的元素数量不能少于 $minItems';
    }
    if (maxItems is int && value.length > maxItems) {
      return '参数 "$path" 的元素数量不能多于 $maxItems';
    }
    final items = rawSchema['items'];
    if (items != null) {
      for (var i = 0; i < value.length; i++) {
        final err = _validateValue(items, value[i], '$path[$i]');
        if (err != null) return err;
      }
    }
    return null;
  }
  if (type == 'string') {
    if (value is! String) return '参数 "$path" 应为字符串';
    final maxLen = rawSchema['maxLength'];
    if (maxLen is int && value.length > maxLen) {
      return '参数 "$path" 过长（最多 $maxLen 字）';
    }
    final enumVals = rawSchema['enum'];
    if (enumVals is List && !enumVals.contains(value)) {
      return '参数 "$path" 只能取：${enumVals.join(' / ')}';
    }
    return null;
  }
  if (type == 'integer') {
    if (value is! num) return '参数 "$path" 应为整数';
    if (value is double && value != value.roundToDouble()) {
      return '参数 "$path" 应为整数';
    }
    final v = value.toInt();
    final min = rawSchema['minimum'];
    final max = rawSchema['maximum'];
    if (min is num && v < min) return '参数 "$path" 不能小于 $min';
    if (max is num && v > max) return '参数 "$path" 不能大于 $max';
    return null;
  }
  if (type == 'number') {
    if (value is! num) return '参数 "$path" 应为数字';
    final min = rawSchema['minimum'];
    final max = rawSchema['maximum'];
    if (min is num && value < min) return '参数 "$path" 不能小于 $min';
    if (max is num && value > max) return '参数 "$path" 不能大于 $max';
    return null;
  }
  if (type == 'boolean') {
    if (value is! bool) return '参数 "$path" 应为布尔值';
    return null;
  }
  final enumVals = rawSchema['enum'];
  if (enumVals is List && !enumVals.contains(value)) {
    return '参数 "$path" 只能取：${enumVals.join(' / ')}';
  }
  return null;
}
