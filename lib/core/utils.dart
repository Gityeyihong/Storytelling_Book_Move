class EmotionTagResult {
  final String? tag;
  final String content;

  const EmotionTagResult({this.tag, required this.content});
}

final _emotionTagRegex = RegExp(r'\[情绪:\s*([^\]]+)\]');

EmotionTagResult parseEmotionTag(String text) {
  final match = _emotionTagRegex.firstMatch(text);
  if (match == null) {
    return EmotionTagResult(content: text);
  }
  final tag = match.group(1)?.trim();
  final content = text.replaceRange(match.start, match.end, '');
  return EmotionTagResult(tag: tag, content: content);
}
