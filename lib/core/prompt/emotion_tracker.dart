/// 情感与关系追踪模块
///
/// 负责追踪角色扮演对话中的情感状态和信任关系变化：
/// - currentSentiment（当前情感值）：范围 -100 到 100，正值为正面情感，负值为负面情感
/// - trustLevel（信任等级）：范围 -100 到 100，反映角色对用户的信任程度
///
/// 设计理念：
/// - 通过预定义的情感影响表（_emotionImpact）将 AI 返回的情绪标签量化为数值
/// - 正面情感同时提升情感值和信任值，负面情感同时降低两者
/// - 根据情感值和信任值的组合区间生成不同等级的关系描述文本
import 'dart:convert';
import 'dart:math';

/// 情感值的绝对上限（最大正面情感）
const _maxValue = 100;

/// 情感值的绝对下限（最大负面情感）
const _minValue = -100;

/// 情感影响量化表
///
/// 将 AI 输出的中文情绪标签映射为情感数值偏移量。
/// 正值表示正面情感（拉近关系），负值表示负面情感（疏远关系），0 表示中性。
/// 数值大小反映情感强度：
/// - 高强度正面（5）：爱意、感激
/// - 中等正面（2-4）：开心、期待
/// - 低强度正面（1）：害羞、同情、好奇、自豪
/// - 中性（0）：平静、惊讶
/// - 低强度负面（-1~-2）：困惑、无聊、疲惫、紧张
/// - 中等负面（-3~-4）：失望、悲伤、恐惧
/// - 高强度负面（-5~-6）：生气、厌恶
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

/// 情感与关系追踪器
///
/// 维护两个核心维度：
/// 1. currentSentiment - 累计情感值，反映整体情感走向
/// 2. trustLevel - 信任等级，正面互动提升，负面互动降低
///
/// 设计决策：
/// - 情感和信任同时受互动影响，但变化幅度不同（情感按影响值变化，信任每次±1）
/// - 所有数值均通过 clamp 限制在 [_minValue, _maxValue] 范围内
/// - 支持 JSON 序列化/反序列化用于状态持久化
class EmotionTracker {
  /// 当前累计情感值，初始为 0（中性）
  int _currentSentiment = 0;

  /// 当前信任等级，初始为 0（中性）
  int _trustLevel = 0;

  /// 创建情感追踪器，初始化为中性状态
  EmotionTracker();

  /// 从 JSON 字符串恢复情感追踪器状态
  ///
  /// [json] - 之前通过 [toJson] 序列化的 JSON 字符串
  /// 解析失败时优雅降级，保持初始中性状态
  EmotionTracker.fromJson(String json) {
    try {
      final map = jsonDecode(json) as Map<String, dynamic>;
      // 使用 num 类型接收再转 int，因为 JSON 解析可能返回 int 或 double
      _currentSentiment = (map['currentSentiment'] as num?)?.toInt() ?? 0;
      _trustLevel = (map['trustLevel'] as num?)?.toInt() ?? 0;
    } catch (_) {
      // 解析失败时保持默认值，不做异常抛出
    }
  }

  /// 获取当前累计情感值
  ///
  /// 正值表示整体情感倾向正面，负值表示整体情感倾向负面
  int get currentSentiment => _currentSentiment;

  /// 获取当前信任等级
  ///
  /// 正值表示信任关系，负值表示不信任关系
  int get trustLevel => _trustLevel;

  /// 根据 AI 返回的情绪标签更新情感和信任值
  ///
  /// [emotion] - AI 输出中的情绪标签（如"开心"、"悲伤"等）
  ///
  /// 更新逻辑：
  /// 1. 从 [_emotionImpact] 表中查找情绪对应的数值偏移量
  /// 2. 将偏移量加到当前情感值上，并钳位至有效范围
  /// 3. 根据偏移量的正负调整信任等级：
  ///    - 正面情感（impact > 0）：信任+1
  ///    - 负面情感（impact < 0）：信任-1
  ///    - 中性情感（impact = 0）：信任不变
  void updateFromEmotion(String emotion) {
    // 查找情绪对应的情感影响值，未找到时默认为 0
    final impact = _emotionImpact[emotion] ?? 0;
    // 更新情感值并钳位，防止超出预设范围
    _currentSentiment = (_currentSentiment + impact).clamp(_minValue, _maxValue);

    // 信任等级变化幅度固定为 1，避免信任过度波动
    if (impact > 0) {
      _trustLevel = (_trustLevel + 1).clamp(_minValue, _maxValue);
    } else if (impact < 0) {
      _trustLevel = (_trustLevel - 1).clamp(_minValue, _maxValue);
    }
  }

  /// 生成当前关系状态的文字描述
  ///
  /// 根据 [currentSentiment] 和 [trustLevel] 的组合区间，
  /// 返回不同亲密度等级的关系描述文本，用于注入 LLM Prompt。
  ///
  /// 区间划分策略（从高到低检查，返回第一个匹配的描述）：
  /// - 深厚羁绊：sentiment>=60 且 trust>=50
  /// - 逐渐升温：sentiment>=30 且 trust>=20
  /// - 互有好感：sentiment>=10 且 trust>=5
  /// - 平淡礼貌：sentiment>=0 且 trust>=0
  /// - 存在隔阂：sentiment>=-10 且 trust>=-5
  /// - 关系紧张：sentiment>=-40 且 trust>=-20
  /// - 充满敌意：sentiment>=-70 且 trust>=-50
  /// - 强烈憎恨：其余最低情况
  String generateRelationshipDescription() {
    // 从最优关系开始逐级检查，确保匹配到最准确的关系描述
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
    // 最差情况：情感值极低，表达强烈的负面关系
    return '对方对你充满了强烈的憎恨。';
  }

  /// 序列化情感追踪器状态为 JSON 字符串
  ///
  /// 用于持久化存储，可通过 [EmotionTracker.fromJson] 恢复
  String toJson() {
    return jsonEncode({
      'currentSentiment': _currentSentiment,
      'trustLevel': _trustLevel,
    });
  }
}
