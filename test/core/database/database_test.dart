import 'package:flutter_test/flutter_test.dart';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:huaben/core/database/database.dart';
import 'package:huaben/core/database/tables.dart';

void main() {
  late AppDatabase database;

  setUp(() {
    database = AppDatabase(NativeDatabase.memory());
  });

  tearDown(() async {
    await database.close();
  });

  group('Conversations 表', () {
    test('插入一条对话并查询', () async {
      final charId = await database.into(database.characters).insert(
            CharactersCompanion.insert(
              name: '测试角色',
              personality: '温柔善良',
            ),
          );

      final id = await database.into(database.conversations).insert(
            ConversationsCompanion.insert(
              characterId: charId,
              title: '测试对话',
            ),
          );

      final result =
          await database.select(database.conversations).getSingle();
      expect(result.title, '测试对话');
      expect(result.characterId, charId);
    });

    test('默认值正确', () async {
      final charId = await database.into(database.characters).insert(
            CharactersCompanion.insert(name: '角色A', personality: '测试人格'),
          );

      await database.into(database.conversations).insert(
            ConversationsCompanion.insert(characterId: charId),
          );

      final result =
          await database.select(database.conversations).getSingle();
      expect(result.title, '新对话');
      expect(result.sceneState,
          '{"location":"未知","timeOfDay":"白天","weather":"晴朗"}');
      expect(
          result.relationshipData, '{"currentSentiment":0,"trustLevel":0}');
      expect(result.narrativePhase, 'introduction');
      expect(result.highlights, isNull);
    });
  });

  group('Characters 表', () {
    test('插入角色并查询', () async {
      final id = await database.into(database.characters).insert(
            CharactersCompanion.insert(
              name: '李白',
              personality: '豪放不羁的诗人',
              avatar: 'assets/avatars/libai.png',
            ),
          );

      final result =
          await database.select(database.characters).getSingle();
      expect(result.id, id);
      expect(result.name, '李白');
      expect(result.personality, '豪放不羁的诗人');
      expect(result.avatar, 'assets/avatars/libai.png');
    });

    test('avatar 可为空', () async {
      final id = await database.into(database.characters).insert(
            CharactersCompanion.insert(
              name: '无头像角色',
              personality: '神秘',
            ),
          );

      final result =
          await database.select(database.characters).getSingle();
      expect(result.avatar, isNull);
    });

    test('expressionMap 可为空', () async {
      final id = await database.into(database.characters).insert(
            CharactersCompanion.insert(
              name: '自定义表情角色',
              personality: '丰富',
              expressionMap: '{"happy":"😊","sad":"😢"}',
            ),
      );

      final result =
          await database.select(database.characters).getSingle();
      expect(result.expressionMap, '{"happy":"😊","sad":"😢"}');
    });
  });

  group('Messages 表', () {
    test('插入消息并查询', () async {
      final charId = await database.into(database.characters).insert(
            CharactersCompanion.insert(name: '角色', personality: '测试'),
          );
      final convId = await database.into(database.conversations).insert(
            ConversationsCompanion.insert(characterId: charId),
          );

      final msgId = await database.into(database.messages).insert(
            MessagesCompanion.insert(
              conversationId: convId,
              role: 'user',
              content: '你好',
            ),
          );

      final result = await database.select(database.messages).getSingle();
      expect(result.id, msgId);
      expect(result.conversationId, convId);
      expect(result.role, 'user');
      expect(result.content, '你好');
    });

    test('查询对话的所有消息', () async {
      final charId = await database.into(database.characters).insert(
            CharactersCompanion.insert(name: '角色B', personality: '测试'),
          );
      final convId = await database.into(database.conversations).insert(
            ConversationsCompanion.insert(characterId: charId),
          );

      await database.into(database.messages).insert(
            MessagesCompanion.insert(
                conversationId: convId, role: 'user', content: '消息1'),
          );
      await database.into(database.messages).insert(
            MessagesCompanion.insert(
                conversationId: convId, role: 'assistant', content: '回复1'),
          );
      await database.into(database.messages).insert(
            MessagesCompanion.insert(
                conversationId: convId, role: 'user', content: '消息2'),
          );

      final messages = await (database.select(database.messages)
            ..where((t) => t.conversationId.equals(convId))
            ..orderBy([(t) => OrderingTerm(expression: t.createdAt)]))
          .get();

      expect(messages.length, 3);
      expect(messages[0].content, '消息1');
      expect(messages[2].content, '消息2');
    });
  });

  group('WorldEntries 表', () {
    test('插入世界书条目并查询', () async {
      final charId = await database.into(database.characters).insert(
            CharactersCompanion.insert(name: '角色C', personality: '测试'),
          );

      final id = await database.into(database.worldEntries).insert(
            WorldEntriesCompanion.insert(
              characterId: charId,
              key: 'sword',
              content: '这把剑曾属于一位伟大的骑士。',
              triggerMode: 'keyword',
              condition: '{"keywords":["剑","武器"]}',
            ),
          );

      final result =
          await database.select(database.worldEntries).getSingle();
      expect(result.id, id);
      expect(result.characterId, charId);
      expect(result.key, 'sword');
      expect(result.content, '这把剑曾属于一位伟大的骑士。');
      expect(result.triggerMode, 'keyword');
      expect(result.condition, '{"keywords":["剑","武器"]}');
      expect(result.active, true);
    });

    test('always 触发模式的条目', () async {
      final charId = await database.into(database.characters).insert(
            CharactersCompanion.insert(name: '角色D', personality: '测试'),
          );

      final id = await database.into(database.worldEntries).insert(
            WorldEntriesCompanion.insert(
              characterId: charId,
              key: 'world_lore',
              content: '这是一个魔法世界。',
              triggerMode: 'always',
            ),
          );

      final result =
          await database.select(database.worldEntries).getSingle();
      expect(result.triggerMode, 'always');
      expect(result.condition, isNull);
      expect(result.active, true);
    });

    test('scene 触发模式的条目', () async {
      final charId = await database.into(database.characters).insert(
            CharactersCompanion.insert(name: '角色E', personality: '测试'),
          );

      await database.into(database.worldEntries).insert(
            WorldEntriesCompanion.insert(
              characterId: charId,
              key: 'forest_scene',
              content: '森林中弥漫着神秘的气息。',
              triggerMode: 'scene',
              condition: '{"location":"森林","timeOfDay":"夜晚"}',
            ),
      );

      final result =
          await database.select(database.worldEntries).getSingle();
      expect(result.triggerMode, 'scene');
      expect(result.condition, '{"location":"森林","timeOfDay":"夜晚"}');
    });

    test('按 active 筛选条目', () async {
      final charId = await database.into(database.characters).insert(
            CharactersCompanion.insert(name: '角色F', personality: '测试'),
          );

      await database.into(database.worldEntries).insert(
            WorldEntriesCompanion.insert(
              characterId: charId,
              key: 'entry_active',
              content: '激活的条目',
              active: true,
            ),
      );
      await database.into(database.worldEntries).insert(
            WorldEntriesCompanion.insert(
              characterId: charId,
              key: 'entry_inactive',
              content: '未激活的条目',
              active: false,
            ),
      );

      final activeEntries = await (database.select(database.worldEntries)
            ..where((t) => t.active.equals(true)))
          .get();

      expect(activeEntries.length, 1);
      expect(activeEntries.first.key, 'entry_active');
    });
  });
}
