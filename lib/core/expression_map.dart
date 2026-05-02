import 'dart:convert';

const _defaultMapping = <String, String>{
  '开心': '😊',
  '悲伤': '😢',
  '生气': '😡',
  '惊讶': '😲',
  '恐惧': '😨',
  '厌恶': '🤢',
  '爱意': '😍',
  '平静': '😌',
  '期待': '🤩',
  '失望': '😞',
  '得意': '😏',
  '害羞': '😳',
  '困惑': '🤔',
  '无聊': '😑',
  '疲惫': '😫',
  '紧张': '😰',
  '自豪': '😤',
  '同情': '🫂',
  '感激': '🥹',
  '好奇': '🧐',
};

const _defaultEmoji = '🤔';

class ExpressionMap {
  final Map<String, String> _mapping;

  ExpressionMap({Map<String, String>? customMapping})
      : _mapping = {
          ..._defaultMapping,
          if (customMapping != null) ...customMapping,
        };

  factory ExpressionMap.fromJson(String? json) {
    if (json == null || json.isEmpty) {
      return ExpressionMap();
    }
    try {
      final map = jsonDecode(json) as Map<String, dynamic>;
      final customMapping = map.map(
        (k, v) => MapEntry(k, v.toString()),
      );
      return ExpressionMap(customMapping: customMapping);
    } catch (_) {
      return ExpressionMap();
    }
  }

  String getEmoji(String emotion) {
    final key = emotion.trim();
    return _mapping[key] ?? _defaultEmoji;
  }

  bool supportsEmotion(String emotion) {
    final key = emotion.trim();
    return _mapping.containsKey(key);
  }

  List<String> get supportedEmotions => _mapping.keys.toList();
}
