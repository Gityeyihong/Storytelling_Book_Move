/// Prompt 模板构建器
///
/// 负责将各组件生成的上下文信息按"七层结构"组装成完整的 LLM Prompt。
///
/// 七层 Prompt 架构（从上到下依次注入）：
/// 1. 基础规则 —— 定义 AI 角色扮演的行为规范和输出格式
/// 2. 角色人格 —— 角色的性格设定、背景故事和行为准则
/// 3. 当前场景 —— 地点、时间、天气等环境信息
/// 4. 心境 —— 角色与用户的情感关系状态
/// 5. 近期重要事件 —— 最近发生的关键剧情摘要（可选）
/// 6. 条件世界书注入 —— 与当前情境匹配的世界观设定（可选）
/// 7. 叙事节奏 —— 当前叙事阶段的写作指导
///
/// 最后附上用户消息作为 AI 需要回复的输入。
///
/// 设计决策：
/// - 每一层之间用空行分隔，增强 Prompt 可读性
/// - 可选层（5、6）仅在数据非空时才注入，避免干扰 AI
/// - 使用 StringBuffer 高效拼接大量文本
class TemplateBuilder {
  /// 创建模板构建器实例
  TemplateBuilder();

  /// 构建完整的 Prompt 文本
  ///
  /// [characterPersonality] - 角色人格描述文本，注入到第二层
  /// [sceneDescription] - 场景描述文本，注入到第三层
  /// [relationshipDescription] - 关系描述文本，注入到第四层
  /// [highlights] - 近期重要事件摘要，可选，注入到第五层
  /// [worldEntries] - 已筛选的世界书条目内容列表，注入到第六层
  /// [narrativeGuidance] - 叙事节奏指导文本，注入到第七层
  /// [userMessage] - 用户当前输入消息，作为 AI 需要回复的内容
  ///
  /// 返回：组装完成的完整 Prompt 字符串
  String buildPrompt({
    required String characterPersonality,
    required String sceneDescription,
    required String relationshipDescription,
    String? highlights,
    List<String> worldEntries = const [],
    required String narrativeGuidance,
    required String userMessage,
  }) {
    final buffer = StringBuffer();

    // ===== 第一层：基础规则 =====
    // 定义 AI 的行为框架，包括角色扮演模式、输出格式要求等
    buffer.writeln('[基础规则]');
    buffer.writeln('你正在与用户进行一对一角色扮演对话。请完全沉浸在你的角色中，以第一人称视角回复。');
    // 强制要求每轮回复首行附带情绪标签，便于 EmotionTracker 解析
    buffer.writeln('每条回复的首行必须是情绪标签，格式为 [情绪: 标签]。');
    buffer.writeln('可用标签：开心、悲伤、生气、惊讶、恐惧、厌恶、爱意、平静、期待、失望、得意、害羞、困惑、无聊、疲惫、紧张、自豪、同情、感激、好奇。');
    buffer.writeln('请根据上下文和对方消息的语境，选择合适的情绪标签。');
    buffer.writeln('回复使用纯文本，不使用 Markdown。保持自然流畅的中文对话风格。');

    // ===== 第二层：角色人格 =====
    // 定义角色的核心人设，AI 以此为基准进行角色扮演
    buffer.writeln();
    buffer.writeln('[角色人格]');
    buffer.writeln(characterPersonality);

    // ===== 第三层：当前场景 =====
    // 提供环境上下文，让 AI 了解角色所处的具体场景
    buffer.writeln();
    buffer.writeln(sceneDescription);

    // ===== 第四层：心境 =====
    // 提供角色与用户的情感关系状态，影响 AI 的回复语气和态度
    buffer.writeln();
    buffer.writeln('[心境]');
    buffer.writeln(relationshipDescription);

    // ===== 第五层：近期重要事件（可选） =====
    // 仅在存在剧情摘要时注入，帮助 AI 回顾关键剧情节点
    if (highlights != null && highlights.isNotEmpty) {
      buffer.writeln();
      buffer.writeln('[最近发生的事]');
      buffer.writeln(highlights);
    }

    // ===== 第六层：条件世界书注入（可选） =====
    // 仅在存在匹配的世界书条目时注入，提供相关世界观背景
    if (worldEntries.isNotEmpty) {
      buffer.writeln();
      buffer.writeln('[世界书]');
      buffer.writeln('以下是与当前情境相关的世界观设定，请在回复中自然地融入这些信息：');
      // 逐条列出世界书内容，以列表项形式呈现
      for (final entry in worldEntries) {
        buffer.writeln('- $entry');
      }
    }

    // ===== 第七层：叙事节奏 =====
    // 注入当前叙事阶段的写作指导，控制 AI 回复的风格和深度
    buffer.writeln();
    buffer.writeln('[叙事节奏]');
    buffer.writeln(narrativeGuidance);

    // ===== 用户输入 =====
    // 最后附上用户消息，AI 将基于以上所有上下文对此消息做出回复
    buffer.writeln();
    buffer.writeln('[用户消息]');
    // 注意：用户消息使用 write 而非 writeln，避免末尾多余换行
    buffer.write(userMessage);

    return buffer.toString();
  }
}
