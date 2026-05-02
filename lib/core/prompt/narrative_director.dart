enum NarrativePhase {
  introduction('引入'),
  development('展开'),
  climax('高潮'),
  resolution('收尾');

  final String label;
  const NarrativePhase(this.label);

  static NarrativePhase fromString(String value) {
    return NarrativePhase.values.firstWhere(
      (p) => p.name == value,
      orElse: () => NarrativePhase.introduction,
    );
  }
}

class NarrativeDirector {
  static const _summaryInterval = 10;

  NarrativePhase _currentPhase = NarrativePhase.introduction;
  int _lastSummaryMessageCount = 0;

  NarrativeDirector();

  NarrativeDirector.fromJson(String json) {
    _currentPhase = NarrativePhase.fromString(json);
  }

  NarrativePhase get currentPhase => _currentPhase;

  NarrativePhase evaluatePhase({
    required int messageCount,
    required int sentiment,
    required int trustLevel,
  }) {
    switch (_currentPhase) {
      case NarrativePhase.introduction:
        if (messageCount >= 5) {
          _currentPhase = NarrativePhase.development;
        }
        break;

      case NarrativePhase.development:
        if (messageCount >= 25 && sentiment < -30) {
          _currentPhase = NarrativePhase.resolution;
        } else if (messageCount >= 15 &&
            (sentiment >= 50 || trustLevel >= 40)) {
          _currentPhase = NarrativePhase.climax;
        }
        break;

      case NarrativePhase.climax:
        if (messageCount >= 40) {
          _currentPhase = NarrativePhase.resolution;
        }
        break;

      case NarrativePhase.resolution:
        break;
    }
    return _currentPhase;
  }

  String generateNarrativeGuidance() {
    switch (_currentPhase) {
      case NarrativePhase.introduction:
        return '当前阶段：引入。注意自然地介绍角色背景和世界观设定，引导用户逐步进入故事。保持轻松友好的语气。';
      case NarrativePhase.development:
        return '当前阶段：展开。逐步深入剧情，发展角色关系。适当增加情节的复杂度和情感深度。';
      case NarrativePhase.climax:
        return '当前阶段：高潮。这是故事最关键的时刻。情感表达要强烈，情节要紧凑。角色应展现出内心深处的真实一面。';
      case NarrativePhase.resolution:
        return '当前阶段：收尾。故事接近尾声，需要给出满意的结局。解答之前留下的悬念，让角色之间的关系有一个明确的定位。';
    }
  }

  bool shouldSummarize({required int messageCount}) {
    return (messageCount - _lastSummaryMessageCount) >= _summaryInterval;
  }

  void resetSummaryCounter() {
    _lastSummaryMessageCount = 0;
  }

  String toJson() => _currentPhase.name;
}
