/// 叙事节奏控制器
///
/// 负责管理故事叙事的阶段推进，模拟经典的四段式叙事结构：
/// - 引入（introduction）：故事开场，介绍角色和世界观
/// - 展开（development）：剧情深入，关系发展
/// - 高潮（climax）：情感和情节的顶点
/// - 收尾（resolution）：故事收束，给出结局
///
/// 阶段转换基于对话轮次（messageCount）、情感值（sentiment）、信任等级（trustLevel）
/// 等客观指标，实现对叙事节奏的自动化控制。
/// 同时还提供摘要触发机制（summaryInterval），在特定轮次间隔触发故事摘要。

/// 叙事阶段枚举
///
/// 定义故事发展的四个阶段，每个阶段都有一个中文标签用于描述。
/// 支持从字符串反序列化，用于状态恢复。
enum NarrativePhase {
  /// 引入阶段：故事初期，介绍角色背景和世界观设定
  introduction('引入'),

  /// 展开阶段：逐步深入剧情，发展角色关系
  development('展开'),

  /// 高潮阶段：故事最关键的时刻，情感强烈、情节紧凑
  climax('高潮'),

  /// 收尾阶段：故事接近尾声，给出满意结局
  resolution('收尾');

  /// 阶段的中文显示标签
  final String label;
  const NarrativePhase(this.label);

  /// 从字符串还原叙事阶段
  ///
  /// [value] - 枚举值的 name 字符串（如 "introduction"）
  /// 未匹配时默认返回 [introduction]（引入阶段）
  static NarrativePhase fromString(String value) {
    return NarrativePhase.values.firstWhere(
      (p) => p.name == value,
      orElse: () => NarrativePhase.introduction,
    );
  }
}

/// 叙事导演
///
/// 掌控故事整体节奏，决定当前处于哪个叙事阶段，
/// 并为每个阶段提供相应的叙事指导文本（注入到 LLM Prompt 中）。
///
/// 设计决策：
/// - 阶段转换不可逆：只能向前推进（introduction -> development -> climax -> resolution）
/// - 转换条件基于复合指标：消息数量 + 情感值 + 信任等级
/// - 摘要触发机制独立于阶段控制，每 N 轮触发一次故事摘要
class NarrativeDirector {
  /// 摘要触发间隔：每 10 轮对话触发一次摘要
  static const _summaryInterval = 10;

  /// 当前叙事阶段，初始为引入阶段
  NarrativePhase _currentPhase = NarrativePhase.introduction;

  /// 上次触发摘要时的消息计数，用于计算距离下次触发的轮次差
  int _lastSummaryMessageCount = 0;

  /// 创建叙事导演，初始化为引入阶段
  NarrativeDirector();

  /// 从 JSON 字符串恢复叙事导演状态
  ///
  /// [json] - 阶段名称字符串（如 "development"）
  /// 解析失败时默认返回引入阶段
  NarrativeDirector.fromJson(String json) {
    _currentPhase = NarrativePhase.fromString(json);
  }

  /// 获取当前叙事阶段
  NarrativePhase get currentPhase => _currentPhase;

  /// 评估并推进叙事阶段
  ///
  /// [messageCount] - 当前对话轮次总数
  /// [sentiment] - 当前累计情感值
  /// [trustLevel] - 当前信任等级
  ///
  /// 返回值：评估后的当前叙事阶段（可能与之前相同或已推进）
  ///
  /// 阶段转换规则：
  /// - 引入 -> 展开：消息数 >= 5（让用户有充分时间了解角色）
  /// - 展开 -> 高潮：消息数 >= 15 且（情感>=50 或 信任>=40）（关系足够深入）
  /// - 展开 -> 收尾：消息数 >= 25 且情感 < -30（关系破裂，提前收尾）
  /// - 高潮 -> 收尾：消息数 >= 40（高潮阶段持续足够久后自然收尾）
  /// - 收尾阶段不会继续转换（终点）
  NarrativePhase evaluatePhase({
    required int messageCount,
    required int sentiment,
    required int trustLevel,
  }) {
    switch (_currentPhase) {
      case NarrativePhase.introduction:
        // 引入阶段：对话超过 5 轮后进入展开阶段
        if (messageCount >= 5) {
          _currentPhase = NarrativePhase.development;
        }
        break;

      case NarrativePhase.development:
        // 展开阶段有两个可能的分支：
        // 1. 关系恶化，提前进入收尾
        if (messageCount >= 25 && sentiment < -30) {
          _currentPhase = NarrativePhase.resolution;
        }
        // 2. 关系足够深入，进入高潮阶段
        else if (messageCount >= 15 &&
            (sentiment >= 50 || trustLevel >= 40)) {
          _currentPhase = NarrativePhase.climax;
        }
        break;

      case NarrativePhase.climax:
        // 高潮阶段：持续较长时间后自然过渡到收尾
        if (messageCount >= 40) {
          _currentPhase = NarrativePhase.resolution;
        }
        break;

      case NarrativePhase.resolution:
        // 收尾是最终阶段，不再转换
        break;
    }
    return _currentPhase;
  }

  /// 生成当前叙事阶段的指导文本
  ///
  /// 返回针对当前阶段的叙事风格和写作建议，用于注入 LLM Prompt。
  /// 不同阶段有不同的风格要求：
  /// - 引入：轻松友好，自然介绍
  /// - 展开：逐步深入，增加复杂度
  /// - 高潮：情感强烈，情节紧凑
  /// - 收尾：满意结局，解答悬念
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

  /// 判断是否应该触发故事摘要
  ///
  /// [messageCount] - 当前消息轮次计数
  /// 返回 true 当距离上次摘要已超过 [_summaryInterval]（10轮）
  ///
  /// 摘要机制用于定期回顾故事进展，帮助 LLM 维持长期上下文连贯性。
  bool shouldSummarize({required int messageCount}) {
    return (messageCount - _lastSummaryMessageCount) >= _summaryInterval;
  }

  /// 重置摘要计数器
  ///
  /// 在完成一次摘要后调用，将计数器归零以开始新的计数周期。
  void resetSummaryCounter() {
    _lastSummaryMessageCount = 0;
  }

  /// 序列化叙事阶段状态为阶段名称字符串
  ///
  /// 用于持久化存储，可通过 [NarrativeDirector.fromJson] 恢复
  String toJson() => _currentPhase.name;
}
