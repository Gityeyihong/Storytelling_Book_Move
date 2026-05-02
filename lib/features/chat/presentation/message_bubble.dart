import 'package:flutter/material.dart';
import 'emotion_avatar.dart';

class MessageBubble extends StatefulWidget {
  final String content;
  final String role;
  final String? emotion;
  final String? reasoning;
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

class _MessageBubbleState extends State<MessageBubble> {
  bool _showReasoning = false;

  @override
  Widget build(BuildContext context) {
    final isUser = widget.role == 'user';
    final theme = Theme.of(context);
    final hasReasoning =
        !isUser && widget.reasoning != null && widget.reasoning!.isNotEmpty;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment:
            isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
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
              crossAxisAlignment:
                  isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
              children: [
                if (widget.emotion != null && !isUser)
                  Padding(
                    padding: const EdgeInsets.only(left: 4, bottom: 2),
                    child:
                        EmotionAvatar(emotion: widget.emotion, size: 18),
                  ),
                if (hasReasoning)
                  GestureDetector(
                    onTap: () =>
                        setState(() => _showReasoning = !_showReasoning),
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 4),
                      constraints: BoxConstraints(
                        maxWidth:
                            MediaQuery.of(context).size.width * 0.65,
                      ),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.amber.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                            color:
                                Colors.amber.withValues(alpha: 0.2)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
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
                              Icon(
                                _showReasoning
                                    ? Icons.expand_less
                                    : Icons.expand_more,
                                size: 14,
                                color: Colors.amber.shade600,
                              ),
                            ],
                          ),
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
                Container(
                  constraints: BoxConstraints(
                    maxWidth: MediaQuery.of(context).size.width * 0.65,
                  ),
                  padding: const EdgeInsets.symmetric(
                      horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: isUser
                        ? theme.colorScheme.primary
                        : theme.colorScheme.surfaceContainerHighest,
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
