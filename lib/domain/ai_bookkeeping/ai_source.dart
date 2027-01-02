/// AI 记账理解引擎生成的草稿来源标记（auto_capture_drafts.source_type）。
///
/// 这三种来源的草稿共用同一套 AI 规则：分类/账户/标签严格匹配、不确定不回落
/// 「其他」、外币/转账需要编辑页确认；与无障碍节点规则解析出来的草稿区分。
library;

const String kAiSourceScreen = 'screen_ai';
const String kAiSourceVoice = 'voice_ai';
const String kAiSourceText = 'text_ai';

bool isAiBookkeepingSource(String? sourceType) =>
    sourceType == kAiSourceScreen ||
    sourceType == kAiSourceVoice ||
    sourceType == kAiSourceText;

/// 待确认卡片/动态中心里展示的来源短标签。
String aiSourceShortLabel(String? sourceType) => switch (sourceType) {
  kAiSourceVoice => '语音记账',
  kAiSourceText => '文字记账',
  _ => '识屏记账',
};
