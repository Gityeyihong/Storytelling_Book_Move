import 'package:flutter_test/flutter_test.dart';
import 'package:huaben/core/prompt/world_entry_selector.dart';

void main() {
  group('WorldEntrySelector', () {
    late WorldEntrySelector selector;

    final sampleEntries = [
      WorldEntry(
        id: 1,
        characterId: 1,
        key: 'sword',
        content: '这把剑曾属于一位伟大的骑士，名为"破晓"。',
        triggerMode: 'keyword',
        condition: '{"keywords":["剑","武器","破晓"]}',
        active: true,
      ),
      WorldEntry(
        id: 2,
        characterId: 1,
        key: 'forest',
        content: '黑暗森林中居住着古老的精灵族。',
        triggerMode: 'scene',
        condition: '{"location":"森林","timeOfDay":"夜晚"}',
        active: true,
      ),
      WorldEntry(
        id: 3,
        characterId: 1,
        key: 'world_lore',
        content: '这个世界由五位神明共同创造。',
        triggerMode: 'always',
        condition: null,
        active: true,
      ),
      WorldEntry(
        id: 4,
        characterId: 1,
        key: 'inactive_entry',
        content: '这个条目不应该被选中。',
        triggerMode: 'always',
        condition: null,
        active: false,
      ),
      WorldEntry(
        id: 5,
        characterId: 1,
        key: 'tavern',
        content: '月光酒馆是冒险者们聚集的地方。',
        triggerMode: 'keyword',
        condition: '{"keywords":["酒馆","旅店","酒"]}',
        active: true,
      ),
      WorldEntry(
        id: 6,
        characterId: 1,
        key: 'desert',
        content: '沙漠中隐藏着远古遗迹。',
        triggerMode: 'scene',
        condition: '{"location":"沙漠","weather":"炎热"}',
        active: true,
      ),
    ];

    setUp(() {
      selector = WorldEntrySelector();
    });

    group('keyword 触发模式', () {
      test('消息中包含关键词时返回匹配条目', () {
        final results = selector.selectEntries(
          sampleEntries,
          messageContent: '我拔出了那把剑。',
          sceneData: {},
        );
        expect(results.length, 2); // sword + always
        expect(results.any((e) => e.key == 'sword'), isTrue);
        expect(results.any((e) => e.key == 'world_lore'), isTrue);
      });

      test('消息包含多个关键词时返回多个条目', () {
        final results = selector.selectEntries(
          sampleEntries,
          messageContent: '我带着剑走进了酒馆。',
          sceneData: {},
        );
        expect(results.any((e) => e.key == 'sword'), isTrue);
        expect(results.any((e) => e.key == 'tavern'), isTrue);
      });

      test('消息不包含关键词时不返回 keyword 条目', () {
        final results = selector.selectEntries(
          sampleEntries,
          messageContent: '你好，今天天气不错。',
          sceneData: {},
        );
        expect(results.any((e) => e.key == 'sword'), isFalse);
        expect(results.any((e) => e.key == 'tavern'), isFalse);
        expect(results.any((e) => e.key == 'world_lore'), isTrue); // always模式
      });
    });

    group('scene 触发模式', () {
      test('场景匹配时返回 scene 条目', () {
        final results = selector.selectEntries(
          sampleEntries,
          messageContent: '',
          sceneData: {'location': '森林', 'timeOfDay': '夜晚', 'weather': '晴朗'},
        );
        expect(results.any((e) => e.key == 'forest'), isTrue);
      });

      test('场景不匹配时不返回 scene 条目', () {
        final results = selector.selectEntries(
          sampleEntries,
          messageContent: '',
          sceneData: {'location': '城市', 'timeOfDay': '白天', 'weather': '晴朗'},
        );
        expect(results.any((e) => e.key == 'forest'), isFalse);
      });

      test('部分场景匹配不算匹配', () {
        final results = selector.selectEntries(
          sampleEntries,
          messageContent: '',
          sceneData: {'location': '森林', 'timeOfDay': '白天'},
        );
        expect(results.any((e) => e.key == 'forest'), isFalse);
      });
    });

    group('always 触发模式', () {
      test('always 条目始终返回', () {
        final results = selector.selectEntries(
          sampleEntries,
          messageContent: '',
          sceneData: {},
        );
        expect(results.any((e) => e.key == 'world_lore'), isTrue);
      });

      test('不活动的条目不返回', () {
        final results = selector.selectEntries(
          sampleEntries,
          messageContent: '',
          sceneData: {},
        );
        expect(results.any((e) => e.key == 'inactive_entry'), isFalse);
      });
    });

    group('复合条件', () {
      test('同时匹配 keyword 和 scene 时返回两者', () {
        final results = selector.selectEntries(
          sampleEntries,
          messageContent: '我在森林中拔出了剑。',
          sceneData: {'location': '森林', 'timeOfDay': '夜晚'},
        );
        expect(results.any((e) => e.key == 'sword'), isTrue);
        expect(results.any((e) => e.key == 'forest'), isTrue);
        expect(results.any((e) => e.key == 'world_lore'), isTrue);
      });

      test('沙漠场景匹配', () {
        final results = selector.selectEntries(
          sampleEntries,
          messageContent: '',
          sceneData: {'location': '沙漠', 'weather': '炎热'},
        );
        expect(results.any((e) => e.key == 'desert'), isTrue);
      });
    });

    group('空输入处理', () {
      test('空条目列表返回空结果', () {
        final results = selector.selectEntries(
          [],
          messageContent: '剑',
          sceneData: {},
        );
        expect(results, isEmpty);
      });

      test('空消息内容不影响 scene 和 always 条目', () {
        final results = selector.selectEntries(
          sampleEntries,
          messageContent: '',
          sceneData: {'location': '沙漠', 'weather': '炎热'},
        );
        expect(results.any((e) => e.key == 'desert'), isTrue);
        expect(results.any((e) => e.key == 'world_lore'), isTrue);
        expect(results.length, 2);
      });
    });

    group('去重', () {
      test('相同条目不重复返回', () {
        final duplicateEntries = [
          sampleEntries[0],
          sampleEntries[0],
        ];
        final results = selector.selectEntries(
          duplicateEntries,
          messageContent: '剑',
          sceneData: {},
        );
        expect(results.length, 1);
      });
    });

    group('无效条件处理', () {
      test('无效条件 JSON 不崩溃', () {
        final badEntry = WorldEntry(
          id: 99,
          characterId: 1,
          key: 'bad',
          content: '内容',
          triggerMode: 'keyword',
          condition: 'invalid json',
          active: true,
        );
        final results = selector.selectEntries(
          [badEntry],
          messageContent: '测试',
          sceneData: {},
        );
        expect(results.any((e) => e.key == 'bad'), isFalse);
      });

      test('condition 为 null 的 keyword 条目不匹配', () {
        final noCondition = WorldEntry(
          id: 100,
          characterId: 1,
          key: 'no_cond',
          content: '内容',
          triggerMode: 'keyword',
          condition: null,
          active: true,
        );
        final results = selector.selectEntries(
          [noCondition],
          messageContent: '测试',
          sceneData: {},
        );
        expect(results, isEmpty);
      });
    });
  });
}
