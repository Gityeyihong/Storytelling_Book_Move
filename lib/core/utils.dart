/// 工具函数文件（utils.dart）
/// 提供通用的辅助工具，主要包括情绪标签解析功能。
/// 情绪标签格式为 [情绪: xxx]，用于在 AI 生成的文本中标记当前情绪状态。

/// 情绪标签解析结果类
/// 封装解析出的情绪标签和去除标签后的纯净文本内容。
class EmotionTagResult {
  /// 解析出的情绪标签（如 "开心"、"悲伤"），未匹配到则为 null
  final String? tag;
  /// 去除情绪标签后的纯净文本内容
  final String content;

  const EmotionTagResult({this.tag, required this.content});
}

/// 情绪标签正则表达式（模块级私有常量）
/// 匹配格式: [情绪: 任意非 ']' 字符]
final _emotionTagRegex = RegExp(r'\[情绪:\s*([^\]]+)\]');

/// 从文本中解析情绪标签
/// 使用正则表达式匹配 [情绪: xxx] 格式，提取情绪标签并移除标签文本。
/// [text] 原始文本，可能包含情绪标签
/// 返回 EmotionTagResult，tag 为解析出的标签（可能为 null），content 为去除标签后的文本
EmotionTagResult parseEmotionTag(String text) {
  final match = _emotionTagRegex.firstMatch(text);
  if (match == null) {
    // 未匹配到情绪标签，返回原始文本
    return EmotionTagResult(content: text);
  }
  // group(1) 为标签内容（去除首尾空白）
  final tag = match.group(1)?.trim();
  // 从原文中移除整个 [情绪: xxx] 标签
  final content = text.replaceRange(match.start, match.end, '');
  return EmotionTagResult(tag: tag, content: content);
}
