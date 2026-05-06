/// 消息气泡组件。
///
/// 本文件实现聊天界面中的单条消息展示组件，支持：
/// - 用户消息和 AI 消息的不同对齐方式（右对齐/左对齐）
/// - 情绪头像展示（AI 消息上方）
/// - 推理/思考过程的可折叠面板（仅 AI 消息）
/// - 消息气泡的圆角边框造型（模仿微信气泡样式）
/// - AI 生成内容免责声明（AI 消息下方）
///
/// 设计决策：
/// - 使用 StatefulWidget 管理推理面板的展开/折叠状态
/// - 气泡最大宽度限制为屏幕宽度的 65%
/// - 推理面板采用琥珀色主题区分于普通消息
library;

import 'package:flutter/material.dart';
import 'emotion_avatar.dart';

/// 消息气泡 Widget。
///
/// 根据 [role] 决定消息的对齐方式和颜色主题。
/// 支持展示 AI 的情绪、推理过程和角色头像。
class MessageBubble extends StatefulWidget {
  /// 消息的纯文本内容
  final String content;

  /// 消息角色：'user' 或 'assistant'
  final String role;

  /// AI 消息关联的情绪标签
  final String? emotion;

  /// AI 消息的推理/思考过程文本
  final String? reasoning;

  /// 角色头像显示文本（通常是表情符号或名称首字）
  final String characterAvatar;

  const MessageBubble({
    super.key,
    required this.content,
    required this.role,
    this.emotion,
    this.reasoning,
    this.characterAvatar = '?',
  });

  @override
  State<MessageBubble> createState() => _MessageBubbleState();
}

/// 消息气泡的状态管理类。
///
/// 维护推理面板的展开/折叠状态 [_showReasoning]。
class _MessageBubbleState extends State<MessageBubble> {
  /// 推理面板是否展开显示
  bool _showReasoning = false;

  @override
  Widget build(BuildContext context) {
    // 判断消息发送者是否为用户
    final isUser = widget.role == 'user';
    final theme = Theme.of(context);
    // 判断是否可显示推理面板（仅 AI 消息且推理内容非空）
    final hasReasoning =
        !isUser && widget.reasoning != null && widget.reasoning!.isNotEmpty;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        // 用户消息右对齐，AI 消息左对齐
        mainAxisAlignment:
            isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
        // 底部对齐，使头像和气泡底部齐平
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          // AI 消息左侧显示角色头像
          if (!isUser) ...[
            CircleAvatar(
              radius: 16,
              backgroundColor: theme.colorScheme.primaryContainer,
              child: Text(widget.characterAvatar,
                  style: TextStyle(
                      fontSize: 14,
                      color: theme.colorScheme.onPrimaryContainer)),
            ),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Column(
              // 用户消息尾部右对齐，AI 消息左对齐
              crossAxisAlignment:
                  isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
              children: [
                // AI 消息顶部显示情绪头像
                if (widget.emotion != null && !isUser)
                  Padding(
                    padding: const EdgeInsets.only(left: 4, bottom: 2),
                    child:
                        EmotionAvatar(emotion: widget.emotion, size: 18),
                  ),
                // 推理/思考过程面板（可折叠）
                if (hasReasoning)
                  GestureDetector(
                    onTap: () =>
                        setState(() => _showReasoning = !_showReasoning),
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 4),
                      // 限制最大宽度避免过宽
                      constraints: BoxConstraints(
                        maxWidth:
                            MediaQuery.of(context).size.width * 0.65,
                      ),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        // 琥珀色半透明背景作为推理面板的主题色
                        color: Colors.amber.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                            color:
                                Colors.amber.withValues(alpha: 0.2)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // 推理面板标题栏：灯泡图标 + "思考过程" + 展开/折叠箭头
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.lightbulb_outline,
                                  size: 13,
                                  color: Colors.amber.shade700),
                              const SizedBox(width: 4),
                              Text('思考过程',
                                  style: TextStyle(
                                      fontSize: 11,
                                      color: Colors.amber.shade700,
                                      fontWeight: FontWeight.w600)),
                              const Spacer(),
                              // 展开/折叠图标切换
                              Icon(
                                _showReasoning
                                    ? Icons.expand_less
                                    : Icons.expand_more,
                                size: 14,
                                color: Colors.amber.shade600,
                              ),
                            ],
                          ),
                          // 展开时显示完整推理内容
                          if (_showReasoning) ...[
                            const SizedBox(height: 4),
                            Text(widget.reasoning!,
                                style: TextStyle(
                                    fontSize: 11,
                                    color: Colors.amber.shade800,
                                    height: 1.4)),
                          ],
                        ],
                      ),
                    ),
                  ),
                // 消息正文气泡
                Container(
                  constraints: BoxConstraints(
                    maxWidth: MediaQuery.of(context).size.width * 0.65,
                  ),
                  padding: const EdgeInsets.symmetric(
                      horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    // 用户消息使用主色，AI 消息使用容器色
                    color: isUser
                        ? theme.colorScheme.primary
                        : theme.colorScheme.surfaceContainerHighest,
                    // 气泡圆角：用户消息右下角为直角，AI 消息左下角为直角（仿微信气泡）
                    borderRadius: BorderRadius.only(
                      topLeft: const Radius.circular(18),
                      topRight: const Radius.circular(18),
                      bottomLeft:
                          isUser ? const Radius.circular(18) : Radius.zero,
                      bottomRight:
                          isUser ? Radius.zero : const Radius.circular(18),
                    ),
                  ),
                  child: Text(widget.content,
                      style: TextStyle(
                          fontSize: 15,
                          color: isUser
                              ? theme.colorScheme.onPrimary
                              : theme.colorScheme.onSurface)),
                ),
                // AI 消息底部显示免责声明："内容由AI生成"
                if (!isUser)
                  Padding(
                    padding: const EdgeInsets.only(left: 4, top: 3),
                    child: Text('内容由AI生成',
                        style: TextStyle(
                            fontSize: 10,
                            color: theme.colorScheme.onSurface
                                .withValues(alpha: 0.25))),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
