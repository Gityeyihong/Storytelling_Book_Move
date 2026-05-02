import 'package:flutter_test/flutter_test.dart';
import 'package:huaben/core/prompt/emotion_tracker.dart';

void main() {
  group('EmotionTracker', () {
    late EmotionTracker tracker;

    setUp(() {
      tracker = EmotionTracker();
    });

    group('初始化', () {
      test('默认关系数据', () {
        expect(tracker.currentSentiment, 0);
        expect(tracker.trustLevel, 0);
      });

      test('从 JSON 加载关系数据', () {
        tracker = EmotionTracker.fromJson('{"currentSentiment":10,"trustLevel":5}');
        expect(tracker.currentSentiment, 10);
        expect(tracker.trustLevel, 5);
      });

      test('从无效 JSON 加载使用默认值', () {
        tracker = EmotionTracker.fromJson('bad json');
        expect(tracker.currentSentiment, 0);
        expect(tracker.trustLevel, 0);
      });
    });

    group('情绪影响关系值', () {
      test('积极情绪增加好感度', () {
        tracker.updateFromEmotion('开心');
        expect(tracker.currentSentiment, greaterThan(0));
        expect(tracker.trustLevel, greaterThanOrEqual(0));
      });

      test('消极情绪降低好感度', () {
        tracker.updateFromEmotion('生气');
        expect(tracker.currentSentiment, lessThan(0));
      });

      test('极度消极情绪大幅降低好感度', () {
        tracker.updateFromEmotion('厌恶');
        final sentiment1 = tracker.currentSentiment;
        tracker = EmotionTracker();
        tracker.updateFromEmotion('开心');
        final sentiment2 = tracker.currentSentiment;
        expect(sentiment1, lessThan(sentiment2));
      });

      test('中性情绪微调关系', () {
        tracker.updateFromEmotion('平静');
        expect(tracker.currentSentiment.abs(), lessThanOrEqual(1));
      });

      test('连续积极情绪累积好感度', () {
        tracker.updateFromEmotion('开心');
        tracker.updateFromEmotion('爱意');
        tracker.updateFromEmotion('感激');
        expect(tracker.currentSentiment, greaterThan(5));
      });
    });

    group('信任值变化', () {
      test('持续积极互动增加信任', () {
        for (var i = 0; i < 10; i++) {
          tracker.updateFromEmotion('开心');
        }
        expect(tracker.trustLevel, greaterThan(3));
      });

      test('负面互动降低信任', () {
        for (var i = 0; i < 5; i++) {
          tracker.updateFromEmotion('生气');
        }
        expect(tracker.trustLevel, lessThan(0));
      });
    });

    group('关系边界', () {
      test('好感度不超过上限', () {
        for (var i = 0; i < 100; i++) {
          tracker.updateFromEmotion('爱意');
        }
        expect(tracker.currentSentiment, lessThanOrEqual(100));
      });

      test('好感度不低于下限', () {
        for (var i = 0; i < 100; i++) {
          tracker.updateFromEmotion('厌恶');
        }
        expect(tracker.currentSentiment, greaterThanOrEqual(-100));
      });

      test('信任值不超过上限', () {
        for (var i = 0; i < 100; i++) {
          tracker.updateFromEmotion('开心');
        }
        expect(tracker.trustLevel, lessThanOrEqual(100));
      });

      test('信任值不低于下限', () {
        for (var i = 0; i < 100; i++) {
          tracker.updateFromEmotion('生气');
        }
        expect(tracker.trustLevel, greaterThanOrEqual(-100));
      });
    });

    group('关系描述', () {
      test('正面关系描述', () {
        tracker = EmotionTracker.fromJson(
            '{"currentSentiment":50,"trustLevel":30}');
        final description = tracker.generateRelationshipDescription();
        expect(description, isNotEmpty);
        expect(description, isNot(contains('陌生')));
      });

      test('负面关系描述', () {
        tracker = EmotionTracker.fromJson(
            '{"currentSentiment":-50,"trustLevel":-30}');
        final description = tracker.generateRelationshipDescription();
        expect(description, isNotEmpty);
      });

      test('中性关系描述', () {
        final description = tracker.generateRelationshipDescription();
        expect(description, isNotEmpty);
      });

      test('不同关系状态生成不同描述', () {
        final neutral = tracker.generateRelationshipDescription();

        tracker = EmotionTracker.fromJson(
            '{"currentSentiment":80,"trustLevel":70}');
        final positive = tracker.generateRelationshipDescription();

        tracker = EmotionTracker.fromJson(
            '{"currentSentiment":-80,"trustLevel":-70}');
        final negative = tracker.generateRelationshipDescription();

        expect(neutral, isNot(equals(positive)));
        expect(neutral, isNot(equals(negative)));
        expect(positive, isNot(equals(negative)));
      });
    });

    group('序列化', () {
      test('导出关系数据为 JSON', () {
        tracker.updateFromEmotion('开心');
        tracker.updateFromEmotion('开心');
        final json = tracker.toJson();
        expect(json, contains('currentSentiment'));
        expect(json, contains('trustLevel'));
      });

      test('JSON 往返一致', () {
        tracker = EmotionTracker.fromJson(
            '{"currentSentiment":42,"trustLevel":7}');
        final json = tracker.toJson();
        final restored = EmotionTracker.fromJson(json);
        expect(restored.currentSentiment, 42);
        expect(restored.trustLevel, 7);
      });
    });
  });
}
