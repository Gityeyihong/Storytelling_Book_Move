import 'dart:convert';
import 'dart:math';

const _maxValue = 100;
const _minValue = -100;

const _emotionImpact = {
  '开心': 3,
  '爱意': 5,
  '感激': 4,
  '期待': 2,
  '得意': 2,
  '害羞': 1,
  '同情': 1,
  '平静': 0,
  '好奇': 1,
  '惊讶': 0,
  '困惑': -1,
  '无聊': -1,
  '疲惫': -2,
  '紧张': -2,
  '失望': -3,
  '悲伤': -4,
  '生气': -5,
  '恐惧': -3,
  '厌恶': -6,
  '自豪': 1,
};

class EmotionTracker {
  int _currentSentiment = 0;
  int _trustLevel = 0;

  EmotionTracker();

  EmotionTracker.fromJson(String json) {
    try {
      final map = jsonDecode(json) as Map<String, dynamic>;
      _currentSentiment = (map['currentSentiment'] as num?)?.toInt() ?? 0;
      _trustLevel = (map['trustLevel'] as num?)?.toInt() ?? 0;
    } catch (_) {}
  }

  int get currentSentiment => _currentSentiment;
  int get trustLevel => _trustLevel;

  void updateFromEmotion(String emotion) {
    final impact = _emotionImpact[emotion] ?? 0;
    _currentSentiment = (_currentSentiment + impact).clamp(_minValue, _maxValue);

    if (impact > 0) {
      _trustLevel = (_trustLevel + 1).clamp(_minValue, _maxValue);
    } else if (impact < 0) {
      _trustLevel = (_trustLevel - 1).clamp(_minValue, _maxValue);
    }
  }

  String generateRelationshipDescription() {
    if (_currentSentiment >= 60 && _trustLevel >= 50) {
      return '你们之间有着深厚的羁绊，彼此信任。';
    }
    if (_currentSentiment >= 30 && _trustLevel >= 20) {
      return '你们的关系正在逐渐升温，相处融洽。';
    }
    if (_currentSentiment >= 10 && _trustLevel >= 5) {
      return '你们互相有好感，愿意进一步了解对方。';
    }
    if (_currentSentiment >= 0 && _trustLevel >= 0) {
      return '你们之间是平淡而礼貌的关系。';
    }
    if (_currentSentiment >= -10 && _trustLevel >= -5) {
      return '你们的关系有些微妙，存在一些隔阂。';
    }
    if (_currentSentiment >= -40 && _trustLevel >= -20) {
      return '对方对你有些不满，关系紧张。';
    }
    if (_currentSentiment >= -70 && _trustLevel >= -50) {
      return '你们之间的关系充满了敌意和不信任。';
    }
    return '对方对你充满了强烈的憎恨。';
  }

  String toJson() {
    return jsonEncode({
      'currentSentiment': _currentSentiment,
      'trustLevel': _trustLevel,
    });
  }
}
