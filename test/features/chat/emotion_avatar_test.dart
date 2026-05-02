import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:huaben/features/chat/presentation/emotion_avatar.dart';

void main() {
  group('EmotionAvatar', () {
    testWidgets('根据情绪渲染对应 Emoji', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: EmotionAvatar(emotion: '开心'),
          ),
        ),
      );

      expect(find.text('😊'), findsOneWidget);
    });

    testWidgets('不同情绪显示不同 Emoji', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Column(
              children: const [
                EmotionAvatar(emotion: '开心'),
                EmotionAvatar(emotion: '悲伤'),
                EmotionAvatar(emotion: '生气'),
              ],
            ),
          ),
        ),
      );

      expect(find.text('😊'), findsOneWidget);
      expect(find.text('😢'), findsOneWidget);
      expect(find.text('😡'), findsOneWidget);
    });

    testWidgets('未知情绪显示默认 Emoji', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: EmotionAvatar(emotion: '不存在的情绪'),
          ),
        ),
      );

      expect(find.text('🤔'), findsOneWidget);
    });

    testWidgets('emotion 为 null 时显示默认 Emoji', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: EmotionAvatar(),
          ),
        ),
      );

      expect(find.text('🤔'), findsOneWidget);
    });

    testWidgets('支持自定义尺寸', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: EmotionAvatar(emotion: '开心', size: 48.0),
          ),
        ),
      );

      final textWidget = tester.widget<Text>(find.text('😊'));
      expect(textWidget.style?.fontSize, 48.0);
    });

    testWidgets('点击触发 onTap 回调', (tester) async {
      String? tappedEmotion;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: EmotionAvatar(
              emotion: '开心',
              onTap: (emotion) => tappedEmotion = emotion,
            ),
          ),
        ),
      );

      await tester.tap(find.text('😊'));
      expect(tappedEmotion, '开心');
    });

    testWidgets('点击触发放大动画', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: EmotionAvatar(emotion: '开心'),
          ),
        ),
      );

      await tester.tap(find.text('😊'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      final scaleWidget =
          tester.widget<AnimatedScale>(find.byType(AnimatedScale));
      expect(scaleWidget.scale, greaterThan(1.0));
    });
  });
}
