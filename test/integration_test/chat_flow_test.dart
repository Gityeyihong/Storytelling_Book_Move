import 'package:flutter_test/flutter_test.dart';
import 'package:huaben/core/utils.dart';
import 'package:huaben/core/expression_map.dart';
import 'package:huaben/core/prompt/scene_manager.dart';
import 'package:huaben/core/prompt/emotion_tracker.dart';
import 'package:huaben/core/prompt/world_entry_selector.dart';
import 'package:huaben/core/prompt/narrative_director.dart';
import 'package:huaben/core/prompt/template_builder.dart';

void main() {
  group('完整聊天流程集成测试', () {
    late SceneManager sceneManager;
    late EmotionTracker emotionTracker;
    late WorldEntrySelector worldEntrySelector;
    late NarrativeDirector narrativeDirector;
    late TemplateBuilder templateBuilder;
    late ExpressionMap expressionMap;

    setUp(() {
      sceneManager = SceneManager();
      emotionTracker = EmotionTracker();
      worldEntrySelector = WorldEntrySelector();
      narrativeDirector = NarrativeDirector();
      templateBuilder = TemplateBuilder();
      expressionMap = ExpressionMap();
    });

    test('完整对话流程：从打招呼到深入交流', () {
      final worldEntries = [
        const WorldEntry(
          id: 1,
          characterId: 1,
          key: 'garden',
          content: '花园中有一棵古老的樱花树，据说能实现恋人的愿望。',
          triggerMode: 'always',
          condition: null,
          active: true,
        ),
      ];

      const characterPersonality =
          '温柔善良的少女，名叫小樱，喜欢在花园中散步。';

      // 第一轮：用户打招呼
      final message1 = '你好，我是新来的。';
      final highlight1 = narrativeDirector.shouldSummarize(messageCount: 1);

      final prompt1 = templateBuilder.buildPrompt(
        characterPersonality: characterPersonality,
        sceneDescription: sceneManager.generateSceneDescription(),
        relationshipDescription:
            emotionTracker.generateRelationshipDescription(),
        highlights: null,
        worldEntries: worldEntries.map((e) => e.content).toList(),
        narrativeGuidance: narrativeDirector.generateNarrativeGuidance(),
        userMessage: message1,
      );

      expect(prompt1, isNotEmpty);
      expect(prompt1, contains('小樱'));

      // 模拟 AI 回复
      const aiReply1 = '[情绪: 害羞]啊，你好...欢迎来到这个花园。';
      final parsed1 = parseEmotionTag(aiReply1);
      expect(parsed1.tag, '害羞');
      expect(parsed1.content, '啊，你好...欢迎来到这个花园。');

      if (parsed1.tag != null) {
        emotionTracker.updateFromEmotion(parsed1.tag!);
        expect(
          expressionMap.getEmoji(parsed1.tag!),
          isNotEmpty,
        );
      }
      sceneManager.analyzeMessage(parsed1.content);

      // 第二轮：用户深入了解
      final message2 = '这棵樱花树好漂亮，有什么故事吗？';
      narrativeDirector.evaluatePhase(
        messageCount: 2,
        sentiment: emotionTracker.currentSentiment,
        trustLevel: emotionTracker.trustLevel,
      );

      final prompt2 = templateBuilder.buildPrompt(
        characterPersonality: characterPersonality,
        sceneDescription: sceneManager.generateSceneDescription(),
        relationshipDescription:
            emotionTracker.generateRelationshipDescription(),
        highlights: null,
        worldEntries: worldEntries.map((e) => e.content).toList(),
        narrativeGuidance: narrativeDirector.generateNarrativeGuidance(),
        userMessage: message2,
      );

      expect(prompt2, contains('樱花'));

      // 模拟 AI 第二轮回覆
      const aiReply2 = '[情绪: 开心]这棵樱花树啊，据说能实现恋人的愿望呢。';
      final parsed2 = parseEmotionTag(aiReply2);
      expect(parsed2.tag, '开心');

      if (parsed2.tag != null) {
        emotionTracker.updateFromEmotion(parsed2.tag!);
      }

      // 验证关系改善
      expect(emotionTracker.currentSentiment, greaterThanOrEqual(0));
    });

    test('情绪标签完整流程：从解析到 Emoji 映射', () {
      const testCases = {
        '[情绪: 开心]今天真是个好日子！': '😊',
        '[情绪: 悲伤]为什么会这样...': '😢',
        '[情绪: 生气]不要再说了！': '😡',
        '[情绪: 惊讶]什么？这是真的吗？': '😲',
        '[情绪: 爱意]你对我真好。': '😍',
      };

      for (final entry in testCases.entries) {
        final result = parseEmotionTag(entry.key);
        expect(result.tag, isNotNull);
        expect(expressionMap.getEmoji(result.tag!), entry.value);
        expect(result.content, isNotEmpty);
      }
    });

    test('场景变化检测', () {
      const messages = [
        '你们走进了昏暗的酒馆，外面下着大雨。',
        '酒馆里的人们都在谈论附近森林的怪事。',
        '一个神秘的旅者走进了酒馆。',
      ];

      for (final message in messages) {
        final locations = sceneManager.detectLocations(message);
        if (locations.isNotEmpty) {
          sceneManager.updateScene(location: locations.first);
        }
        final weather = sceneManager.detectWeather(message);
        if (weather != null) {
          sceneManager.updateScene(weather: weather);
        }
        sceneManager.analyzeMessage(message);
      }

      expect(sceneManager.sceneState.location, '酒馆');
      expect(sceneManager.sceneState.weather, '下雨');
    });

    test('叙事阶段推进', () {
      expect(narrativeDirector.currentPhase, NarrativePhase.introduction);

      // 模拟多轮对话推进阶段
      for (var i = 0; i < 6; i++) {
        emotionTracker.updateFromEmotion('开心');
        narrativeDirector.evaluatePhase(
          messageCount: i + 1,
          sentiment: emotionTracker.currentSentiment,
          trustLevel: emotionTracker.trustLevel,
        );
      }

      expect(narrativeDirector.currentPhase, NarrativePhase.development);
      expect(narrativeDirector.generateNarrativeGuidance(), contains('展开'));
    });

    test('世界书条件筛选', () {
      final entries = [
        const WorldEntry(
          id: 1,
          characterId: 1,
          key: 'tavern',
          content: '酒馆信息',
          triggerMode: 'keyword',
          condition: '{"keywords":["酒馆","旅店"]}',
          active: true,
        ),
        const WorldEntry(
          id: 2,
          characterId: 1,
          key: 'night_forest',
          content: '夜晚森林信息',
          triggerMode: 'scene',
          condition: '{"location":"森林","timeOfDay":"夜晚"}',
          active: true,
        ),
        const WorldEntry(
          id: 3,
          characterId: 1,
          key: 'always_lore',
          content: '永久世界信息',
          triggerMode: 'always',
          condition: null,
          active: true,
        ),
      ];

      final results = worldEntrySelector.selectEntries(
        entries,
        messageContent: '我们去酒馆吧',
        sceneData: {'location': '城市', 'timeOfDay': '白天', 'weather': '晴朗'},
      );

      expect(results.length, 2);
      expect(results.any((e) => e.key == 'tavern'), isTrue);
      expect(results.any((e) => e.key == 'always_lore'), isTrue);
      expect(results.any((e) => e.key == 'night_forest'), isFalse);
    });
  });
}
