import 'package:flutter_test/flutter_test.dart';
import 'package:huaben/core/expression_map.dart';
import 'package:huaben/core/utils.dart';

void main() {
  group('parseEmotionTag', () {
    test('从文本中提取情绪标签和纯净内容', () {
      final result = parseEmotionTag('[情绪: 开心]你好，今天天气真好！');
      expect(result.tag, '开心');
      expect(result.content, '你好，今天天气真好！');
    });

    test('无情绪标签时返回 null tag 和原始内容', () {
      final result = parseEmotionTag('你好，今天天气真好！');
      expect(result.tag, isNull);
      expect(result.content, '你好，今天天气真好！');
    });

    test('只有情绪标签时返回空内容', () {
      final result = parseEmotionTag('[情绪: 悲伤]');
      expect(result.tag, '悲伤');
      expect(result.content, '');
    });

    test('情绪标签在中间时也能正确提取', () {
      final result = parseEmotionTag('前面内容[情绪: 生气]后面内容');
      expect(result.tag, '生气');
      expect(result.content, '前面内容后面内容');
    });

    test('内容中包含方括号但不是情绪标签时不误提取', () {
      final result = parseEmotionTag('这是一个[示例]文本');
      expect(result.tag, isNull);
      expect(result.content, '这是一个[示例]文本');
    });

    test('空字符串', () {
      final result = parseEmotionTag('');
      expect(result.tag, isNull);
      expect(result.content, '');
    });

    test('流式接收时部分标签不误解析', () {
      final result1 = parseEmotionTag('[情绪');
      expect(result1.tag, isNull);
      expect(result1.content, '[情绪');

      final result2 = parseEmotionTag('[情绪: 开心');
      expect(result2.tag, isNull);
      expect(result2.content, '[情绪: 开心');

      final result3 = parseEmotionTag('[情绪: 开心]');
      expect(result3.tag, '开心');
      expect(result3.content, '');
    });
  });

  group('ExpressionMap - 默认映射', () {
    test('基本情绪对应正确的 Emoji', () {
      final em = ExpressionMap();
      expect(em.getEmoji('开心'), '😊');
      expect(em.getEmoji('悲伤'), '😢');
      expect(em.getEmoji('生气'), '😡');
      expect(em.getEmoji('惊讶'), '😲');
      expect(em.getEmoji('恐惧'), '😨');
      expect(em.getEmoji('厌恶'), '🤢');
      expect(em.getEmoji('爱意'), '😍');
      expect(em.getEmoji('平静'), '😌');
      expect(em.getEmoji('期待'), '🤩');
      expect(em.getEmoji('失望'), '😞');
    });

    test('未知情绪返回默认 Emoji', () {
      final em = ExpressionMap();
      expect(em.getEmoji('不存在的情绪'), '🤔');
      expect(em.getEmoji(''), '🤔');
    });

    test('getEmoji 处理前后空格', () {
      final em = ExpressionMap();
      expect(em.getEmoji('  开心  '), '😊');
      expect(em.getEmoji(' 悲伤'), '😢');
    });

    test('获取所有支持的情绪列表', () {
      final em = ExpressionMap();
      final emotions = em.supportedEmotions;
      expect(emotions.contains('开心'), isTrue);
      expect(emotions.contains('悲伤'), isTrue);
      expect(emotions.length, greaterThan(5));
    });

    test('检查情绪是否被支持', () {
      final em = ExpressionMap();
      expect(em.supportsEmotion('开心'), isTrue);
      expect(em.supportsEmotion('不存在的情绪'), isFalse);
    });
  });

  group('ExpressionMap - 自定义映射', () {
    test('自定义映射覆盖默认值', () {
      final customMap = {'开心': '🎉', '悲伤': '💔'};
      final em = ExpressionMap(customMapping: customMap);
      expect(em.getEmoji('开心'), '🎉');
      expect(em.getEmoji('悲伤'), '💔');
      expect(em.getEmoji('生气'), '😡'); // fallback to default
    });

    test('自定义映射中的新情绪', () {
      final customMap = {'傲娇': '😤', '羞涩': '😳'};
      final em = ExpressionMap(customMapping: customMap);
      expect(em.getEmoji('傲娇'), '😤');
      expect(em.getEmoji('羞涩'), '😳');
    });

    test('从 JSON 字符串构建自定义映射', () {
      final json = '{"开心":"🎉","悲伤":"💔"}';
      final em = ExpressionMap.fromJson(json);
      expect(em.getEmoji('开心'), '🎉');
      expect(em.getEmoji('悲伤'), '💔');
      expect(em.supportsEmotion('傲娇'), isFalse);
    });

    test('null JSON 使用默认映射', () {
      final em = ExpressionMap.fromJson(null);
      expect(em.getEmoji('开心'), '😊');
    });

    test('无效 JSON 使用默认映射', () {
      final em = ExpressionMap.fromJson('invalid json');
      expect(em.getEmoji('开心'), '😊');
    });
  });

  group('EmotionTagResult', () {
    test('parseEmotionTag 返回的 tag 可用于 ExpressionMap', () {
      final result = parseEmotionTag('[情绪: 惊讶]居然是这样！');
      final em = ExpressionMap();
      if (result.tag != null) {
        expect(em.getEmoji(result.tag!), '😲');
      }
    });

    test('完整流程：标签解析 + Emoji 映射', () {
      final em = ExpressionMap();
      const messages = [
        '[情绪: 开心]今天天气真好！',
        '[情绪: 悲伤]下雨了...',
        '普通消息没有标签',
        '[情绪: 生气]不许动！',
      ];

      final expected = ['😊', '😢', null, '😡'];
      for (var i = 0; i < messages.length; i++) {
        final result = parseEmotionTag(messages[i]);
        if (result.tag != null) {
          expect(em.getEmoji(result.tag!), expected[i]);
        } else {
          expect(result.tag, isNull);
        }
      }
    });
  });
}
