import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:huaben/features/chat/presentation/chat_screen.dart';

void main() {
  group('ChatScreen', () {
    testWidgets('显示 AppBar 标题', (tester) async {
      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: ChatScreen(),
          ),
        ),
      );

      expect(find.text('话本'), findsOneWidget);
    });

    testWidgets('底部有消息输入框', (tester) async {
      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: ChatScreen(),
          ),
        ),
      );

      expect(find.byType(TextField), findsOneWidget);
    });

    testWidgets('有发送按钮', (tester) async {
      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: ChatScreen(),
          ),
        ),
      );

      expect(find.byType(IconButton), findsWidgets);
    });

    testWidgets('消息列表从空状态开始', (tester) async {
      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: ChatScreen(),
          ),
        ),
      );

      expect(find.byType(MessageBubble), findsNothing);
    });

    testWidgets('输入文字并点击发送', (tester) async {
      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: ChatScreen(),
          ),
        ),
      );

      await tester.enterText(find.byType(TextField), '你好');
      await tester.pump();

      final sendButton = find.byIcon(Icons.send);
      await tester.tap(sendButton);
      await tester.pump();
    });
  });
}
