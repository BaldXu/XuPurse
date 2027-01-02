/// 含凭据的 AI 配置类 SharedPreferences 键。
///
/// 普通备份不带走这些键；旧版 V2 备份恢复时也不能把它们写回，否则可能用
/// 旧备份里的配置（以及明文 API Key）覆盖本机当前 AI 配置。
const Set<String> kAiConfigPrefKeys = {
  'ai_configs',
  'ai_current_id',
  'ai_capabilities_v1',
};
