import 'package:flutter_test/flutter_test.dart';
import 'package:huaben/core/prompt/narrative_director.dart';

void main() {
  group('NarrativeDirector', () {
    late NarrativeDirector director;

    setUp(() {
      director = NarrativeDirector();
    });

    group('叙事阶段判定', () {
      test('初始阶段为 introduction', () {
        expect(director.currentPhase, NarrativePhase.introduction);
      });

      test('从 JSON 加载叙事阶段', () {
        director = NarrativeDirector.fromJson('development');
        expect(director.currentPhase, NarrativePhase.development);
      });

      test('无效阶段名称使用默认值', () {
        director = NarrativeDirector.fromJson('invalid');
        expect(director.currentPhase, NarrativePhase.introduction);
      });

      test('消息数达到阈值从 introduction 进入 development', () {
        director = NarrativeDirector.fromJson('introduction');
        final newPhase = director.evaluatePhase(
          messageCount: 6,
          sentiment: 10,
          trustLevel: 5,
        );
        expect(newPhase, NarrativePhase.development);
      });

      test('消息数不足时保持 introduction', () {
        director = NarrativeDirector.fromJson('introduction');
        final newPhase = director.evaluatePhase(
          messageCount: 3,
          sentiment: 10,
          trustLevel: 5,
        );
        expect(newPhase, NarrativePhase.introduction);
      });

      test('高好感度从 development 进入 climax', () {
        director = NarrativeDirector.fromJson('development');
        final newPhase = director.evaluatePhase(
          messageCount: 20,
          sentiment: 60,
          trustLevel: 50,
        );
        expect(newPhase, NarrativePhase.climax);
      });

      test('低好感度从 development 进入 resolution', () {
        director = NarrativeDirector.fromJson('development');
        final newPhase = director.evaluatePhase(
          messageCount: 30,
          sentiment: -50,
          trustLevel: -30,
        );
        expect(newPhase, NarrativePhase.resolution);
      });

      test('climax 阶段不会回退到 development', () {
        director = NarrativeDirector.fromJson('climax');
        final newPhase = director.evaluatePhase(
          messageCount: 5,
          sentiment: 10,
          trustLevel: 5,
        );
        expect(newPhase, NarrativePhase.climax);
      });

      test('resolution 阶段保持不变', () {
        director = NarrativeDirector.fromJson('resolution');
        final newPhase = director.evaluatePhase(
          messageCount: 100,
          sentiment: 100,
          trustLevel: 100,
        );
        expect(newPhase, NarrativePhase.resolution);
      });
    });

    group('叙事指引生成', () {
      test('introduction 阶段叙事指引', () {
        director = NarrativeDirector.fromJson('introduction');
        final guidance = director.generateNarrativeGuidance();
        expect(guidance, isNotEmpty);
        expect(guidance, contains('引入'));
      });

      test('development 阶段叙事指引', () {
        director = NarrativeDirector.fromJson('development');
        final guidance = director.generateNarrativeGuidance();
        expect(guidance, contains('展开'));
      });

      test('climax 阶段叙事指引', () {
        director = NarrativeDirector.fromJson('climax');
        final guidance = director.generateNarrativeGuidance();
        expect(guidance, contains('高潮'));
      });

      test('resolution 阶段叙事指引', () {
        director = NarrativeDirector.fromJson('resolution');
        final guidance = director.generateNarrativeGuidance();
        expect(guidance, contains('收尾'));
      });

      test('不同阶段生成不同的指引', () {
        director = NarrativeDirector.fromJson('introduction');
        final intro = director.generateNarrativeGuidance();
        director = NarrativeDirector.fromJson('climax');
        final climax = director.generateNarrativeGuidance();
        expect(intro, isNot(equals(climax)));
      });
    });

    group('摘要触发判断', () {
      test('消息数达到摘要阈值时触发', () {
        final shouldSummarize = director.shouldSummarize(messageCount: 10);
        expect(shouldSummarize, isTrue);
      });

      test('消息数不足时不触发', () {
        final shouldSummarize = director.shouldSummarize(messageCount: 5);
        expect(shouldSummarize, isFalse);
      });

      test('重置摘要计数器', () {
        director = NarrativeDirector.fromJson('development');
        director.evaluatePhase(
          messageCount: 12,
          sentiment: 30,
          trustLevel: 20,
        );
        director.resetSummaryCounter();
        final shouldSummarize = director.shouldSummarize(messageCount: 1);
        expect(shouldSummarize, isFalse);
      });
    });

    group('阶段描述', () {
      test('所有阶段有中文名称', () {
        expect(NarrativePhase.introduction.label, '引入');
        expect(NarrativePhase.development.label, '展开');
        expect(NarrativePhase.climax.label, '高潮');
        expect(NarrativePhase.resolution.label, '收尾');
      });
    });
  });
}
