import 'package:drift/drift.dart';
import 'package:huaben/core/database/database.dart';
import 'package:huaben/core/logger/app_logger.dart';

class ChatRepository {
  final AppDatabase _db;
  final AppLogger _logger = AppLogger();

  ChatRepository(this._db);

  Future<T> _safe<T>(Future<T> Function() op, String label) async {
    try {
      return await op();
    } catch (e, st) {
      _logger.error('$label 失败: $e');
      rethrow;
    }
  }

  // Conversations
  Future<List<Conversation>> getConversations(int characterId) {
    return _safe(() async {
      final q = _db.select(_db.conversations)
        ..where((row) => row.characterId.equals(characterId))
        ..orderBy(
            [(u) => OrderingTerm(expression: u.createdAt, mode: OrderingMode.desc)]);
      return q.get();
    }, 'getConversations');
  }

  Future<Conversation?> getConversation(int id) {
    return _safe(() async {
      final q = _db.select(_db.conversations)
        ..where((row) => row.id.equals(id));
      return q.getSingleOrNull();
    }, 'getConversation');
  }

  Future<int> createConversation(int characterId, {String title = '新对话'}) {
    return _safe(() async {
      return _db.into(_db.conversations).insert(
            ConversationsCompanion.insert(
                characterId: characterId, title: Value(title)),
          );
    }, 'createConversation');
  }

  Future<void> updateConversation(Conversation conv) {
    return _safe(
        () => _db.update(_db.conversations).replace(conv), 'updateConversation');
  }

  Future<void> deleteConversation(int id) {
    return _safe(() async {
      await _db.transaction(() async {
        await (_db.delete(_db.messages)
              ..where((m) => m.conversationId.equals(id)))
            .go();
        await (_db.delete(_db.conversations)..where((c) => c.id.equals(id)))
            .go();
      });
    }, 'deleteConversation');
  }

  // Messages
  Future<List<Message>> getMessages(int conversationId) {
    return _safe(() async {
      final q = _db.select(_db.messages)
        ..where((m) => m.conversationId.equals(conversationId))
        ..orderBy([(u) => OrderingTerm(expression: u.createdAt)]);
      return q.get();
    }, 'getMessages');
  }

  Future<void> saveMessage({
    required int conversationId,
    required String role,
    required String content,
  }) {
    return _safe(() async {
      // Validate inputs
      if (conversationId <= 0) throw ArgumentError('无效的对话ID');
      if (content.isEmpty) throw ArgumentError('消息内容为空');
      if (role != 'user' && role != 'assistant') throw ArgumentError('无效的角色');

      // Verify conversation exists
      final conv = await getConversation(conversationId);
      if (conv == null) throw StateError('对话不存在');

      await _db.into(_db.messages).insert(
            MessagesCompanion.insert(
              conversationId: conversationId,
              role: role,
              content: content,
            ),
          );
    }, 'saveMessage');
  }

  // World Entries
  Future<List<WorldEntry>> getWorldEntries(int characterId) {
    return _safe(() async {
      final q = _db.select(_db.worldEntries)
        ..where((w) => w.characterId.equals(characterId));
      return q.get();
    }, 'getWorldEntries');
  }

  Future<List<WorldEntry>> getActiveWorldEntries(int characterId) {
    return _safe(() async {
      final q = _db.select(_db.worldEntries)
        ..where((w) =>
            w.characterId.equals(characterId) & w.active.equals(true));
      return q.get();
    }, 'getActiveWorldEntries');
  }

  Future<int> addWorldEntry({
    required int characterId,
    required String key,
    required String content,
    String triggerMode = 'keyword',
    String? condition,
    bool active = true,
  }) {
    return _safe(() async {
      if (key.isEmpty) throw ArgumentError('条目名称为空');
      if (content.isEmpty) throw ArgumentError('条目内容为空');
      return _db.into(_db.worldEntries).insert(
            WorldEntriesCompanion.insert(
              characterId: characterId,
              key: key,
              content: content,
              triggerMode: Value(triggerMode),
              condition: Value(condition),
              active: Value(active),
            ),
          );
    }, 'addWorldEntry');
  }

  Future<void> updateWorldEntry(WorldEntry entry) {
    return _safe(
        () => _db.update(_db.worldEntries).replace(entry), 'updateWorldEntry');
  }

  Future<void> deleteWorldEntry(int id) {
    return _safe(() async {
      await (_db.delete(_db.worldEntries)..where((w) => w.id.equals(id))).go();
    }, 'deleteWorldEntry');
  }

  Future<void> deleteWorldEntriesForCharacter(int characterId) {
    return _safe(() async {
      await (_db.delete(_db.worldEntries)
            ..where((w) => w.characterId.equals(characterId)))
          .go();
    }, 'deleteWorldEntriesForCharacter');
  }
}
