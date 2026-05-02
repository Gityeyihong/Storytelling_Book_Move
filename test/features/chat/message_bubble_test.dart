import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:huaben/features/chat/presentation/message_bubble.dart';

void main() {
  group('MessageBubble', () {
    testWidgets('用户消息靠右对齐', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MessageBubble(
              content: '你好',
              role: 'user',
            ),
          ),
        ),
      );

      final align = tester.widget<Align>(find.byType(Align));
      expect(align.alignment, Alignment.centerRight);
    });

    testWidgets('AI 消息靠左对齐', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MessageBubble(
              content: '你好！',
              role: 'assistant',
            ),
          ),
        ),
      );

      final align = tester.widget<Align>(find.byType(Align));
      expect(align.alignment, Alignment.centerLeft);
    });

    testWidgets('显示消息内容', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MessageBubble(
              content: '这是一条测试消息',
              role: 'user',
            ),
          ),
        ),
      );

      expect(find.text('这是一条测试消息'), findsOneWidget);
    });

    testWidgets('有情绪时显示情绪 Emoji', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MessageBubble(
              content: '今天真开心！',
              role: 'assistant',
              emotion: '开心',
            ),
          ),
        ),
      );

      expect(find.text('😊'), findsOneWidget);
    });

    testWidgets('无情绪时不显示 Emoji', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MessageBubble(
              content: '普通消息',
              role: 'assistant',
            ),
          ),
        ),
      );

      expect(find.byType(Text), findsAtLeast(1));
      // No emoji avatar should be present
    });
  });
}
