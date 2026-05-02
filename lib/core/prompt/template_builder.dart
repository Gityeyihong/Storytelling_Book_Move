class TemplateBuilder {
  TemplateBuilder();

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

    // 第一层：基础规则
    buffer.writeln('[基础规则]');
    buffer.writeln('你正在与用户进行一对一角色扮演对话。请完全沉浸在你的角色中，以第一人称视角回复。');
    buffer.writeln('每条回复的首行必须是情绪标签，格式为 [情绪: 标签]。');
    buffer.writeln('可用标签：开心、悲伤、生气、惊讶、恐惧、厌恶、爱意、平静、期待、失望、得意、害羞、困惑、无聊、疲惫、紧张、自豪、同情、感激、好奇。');
    buffer.writeln('请根据上下文和对方消息的语境，选择合适的情绪标签。');
    buffer.writeln('回复使用纯文本，不使用 Markdown。保持自然流畅的中文对话风格。');

    // 第二层：角色人格
    buffer.writeln();
    buffer.writeln('[角色人格]');
    buffer.writeln(characterPersonality);

    // 第三层：当前场景
    buffer.writeln();
    buffer.writeln(sceneDescription);

    // 第四层：心境
    buffer.writeln();
    buffer.writeln('[心境]');
    buffer.writeln(relationshipDescription);

    // 第五层：近期重要事件（如有）
    if (highlights != null && highlights.isNotEmpty) {
      buffer.writeln();
      buffer.writeln('[最近发生的事]');
      buffer.writeln(highlights);
    }

    // 第六层：条件世界书注入（如有）
    if (worldEntries.isNotEmpty) {
      buffer.writeln();
      buffer.writeln('[世界书]');
      buffer.writeln('以下是与当前情境相关的世界观设定，请在回复中自然地融入这些信息：');
      for (final entry in worldEntries) {
        buffer.writeln('- $entry');
      }
    }

    // 第七层：叙事节奏
    buffer.writeln();
    buffer.writeln('[叙事节奏]');
    buffer.writeln(narrativeGuidance);

    // 用户输入
    buffer.writeln();
    buffer.writeln('[用户消息]');
    buffer.write(userMessage);

    return buffer.toString();
  }
}
