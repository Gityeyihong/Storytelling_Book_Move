/// 聊天数据的数据库仓库层。
///
/// 本文件封装了聊天相关的所有数据库 CRUD 操作，包括：
/// - 对话（Conversation）的增删改查
/// - 消息（Message）的保存和查询
/// - 世界条目（WorldEntry）的增删改查和按角色筛选
///
/// 设计决策：
/// - 所有数据库操作通过统一的 _safe 包装器执行，统一错误处理和日志记录
/// - 使用 Drift（SQLite ORM）作为数据库抽象层
/// - 删除对话时通过事务级联删除关联消息，保证数据一致性
/// - 世界条目支持按 active 状态筛选，用于控制哪些条目参与上下文构建
library;

import 'package:drift/drift.dart';
import 'package:huaben/core/database/database.dart';
import 'package:huaben/core/logger/app_logger.dart';

/// 聊天仓库类，封装聊天相关数据的持久化操作。
///
/// 作为数据访问层，隔离上层业务逻辑与底层数据库实现。
/// 所有公开方法均返回 Future，支持异步调用。
class ChatRepository {
  /// 应用数据库实例（Drift ORM）
  final AppDatabase _db;

  /// 日志服务实例
  final AppLogger _logger = AppLogger();

  /// 构造函数。
  ///
  /// [_db]：应用数据库实例，由 Riverpod Provider 注入
  ChatRepository(this._db);

  /// 统一的数据库操作安全包装器。
  ///
  /// [op]：要执行的异步数据库操作
  /// [label]：操作名称标签，用于错误日志
  ///
  /// 返回类型参数 T 由具体操作决定。
  /// 捕获所有异常，记录错误日志后重新抛出，保持错误传播。
  Future<T> _safe<T>(Future<T> Function() op, String label) async {
    try {
      return await op();
    } catch (e, st) {
      _logger.error('$label 失败: $e');
      rethrow;
    }
  }

  // Conversations
  // --- 对话管理 ---

  /// 获取指定角色的所有对话列表，按创建时间降序排列。
  ///
  /// [characterId]：角色 ID
  /// 返回：该角色下的对话列表，最新的排在最前面
  Future<List<Conversation>> getConversations(int characterId) {
    return _safe(() async {
      final q = _db.select(_db.conversations)
        ..where((row) => row.characterId.equals(characterId))
        ..orderBy(
            [(u) => OrderingTerm(expression: u.createdAt, mode: OrderingMode.desc)]);
      return q.get();
    }, 'getConversations');
  }

  /// 根据 ID 获取单个对话，不存在时返回 null。
  ///
  /// [id]：对话 ID
  /// 返回：对话对象或 null
  Future<Conversation?> getConversation(int id) {
    return _safe(() async {
      final q = _db.select(_db.conversations)
        ..where((row) => row.id.equals(id));
      return q.getSingleOrNull();
    }, 'getConversation');
  }

  /// 为指定角色创建新对话。
  ///
  /// [characterId]：关联的角色 ID
  /// [title]：对话标题，默认为 '新对话'
  /// 返回：新创建的对话 ID
  Future<int> createConversation(int characterId, {String title = '新对话'}) {
    return _safe(() async {
      return _db.into(_db.conversations).insert(
            ConversationsCompanion.insert(
                characterId: characterId, title: Value(title)),
          );
    }, 'createConversation');
  }

  /// 更新已有对话的信息。
  ///
  /// [conv]：更新后的对话对象
  Future<void> updateConversation(Conversation conv) {
    return _safe(
        () => _db.update(_db.conversations).replace(conv), 'updateConversation');
  }

  /// 删除指定对话及其所有关联消息。
  ///
  /// [id]：要删除的对话 ID
  ///
  /// 使用数据库事务确保原子性：
  /// 1. 先删除该对话下的所有消息
  /// 2. 再删除对话本身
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
  // --- 消息管理 ---

  /// 获取指定对话的所有消息，按创建时间升序排列。
  ///
  /// [conversationId]：对话 ID
  /// 返回：消息列表，时间顺序排列（较早的消息在前）
  Future<List<Message>> getMessages(int conversationId) {
    return _safe(() async {
      final q = _db.select(_db.messages)
        ..where((m) => m.conversationId.equals(conversationId))
        ..orderBy([(u) => OrderingTerm(expression: u.createdAt)]);
      return q.get();
    }, 'getMessages');
  }

  /// 保存单条消息到数据库。
  ///
  /// [conversationId]：所属对话 ID
  /// [role]：消息角色，必须是 'user' 或 'assistant'
  /// [content]：消息文本内容
  ///
  /// 保存前会进行三重验证：
  /// 1. 对话 ID 必须有效（大于 0）
  /// 2. 消息内容不能为空
  /// 3. 角色必须是 'user' 或 'assistant'
  /// 4. 验证对话存在性，防止插入孤立的幽灵消息
  Future<void> saveMessage({
    required int conversationId,
    required String role,
    required String content,
  }) {
    return _safe(() async {
      // Validate inputs
      // 输入验证：检查对话 ID、内容非空、角色合法性
      if (conversationId <= 0) throw ArgumentError('无效的对话ID');
      if (content.isEmpty) throw ArgumentError('消息内容为空');
      if (role != 'user' && role != 'assistant') throw ArgumentError('无效的角色');

      // Verify conversation exists
      // 验证对话存在，防止插入幽灵消息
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
  // --- 世界条目管理 ---

  /// 获取指定角色的所有世界条目。
  ///
  /// [characterId]：角色 ID
  /// 返回：该角色的全部世界条目列表（含激活和非激活）
  Future<List<WorldEntry>> getWorldEntries(int characterId) {
    return _safe(() async {
      final q = _db.select(_db.worldEntries)
        ..where((w) => w.characterId.equals(characterId));
      return q.get();
    }, 'getWorldEntries');
  }

  /// 获取指定角色的所有激活状态的世界条目。
  ///
  /// [characterId]：角色 ID
  /// 返回：仅包含 active=true 的世界条目列表
  ///
  /// 此方法用于构建聊天上下文，只加载当前启用的世界信息。
  Future<List<WorldEntry>> getActiveWorldEntries(int characterId) {
    return _safe(() async {
      final q = _db.select(_db.worldEntries)
        ..where((w) =>
            w.characterId.equals(characterId) & w.active.equals(true));
      return q.get();
    }, 'getActiveWorldEntries');
  }

  /// 添加新的世界条目。
  ///
  /// [characterId]：关联的角色 ID
  /// [key]：条目名称/键
  /// [content]：条目内容描述
  /// [triggerMode]：触发模式，默认为 'keyword'（关键词触发）
  /// [condition]：触发条件（可选），如关键词列表
  /// [active]：是否激活，默认为 true
  /// 返回：新创建的世界条目 ID
  Future<int> addWorldEntry({
    required int characterId,
    required String key,
    required String content,
    String triggerMode = 'keyword',
    String? condition,
    bool active = true,
  }) {
    return _safe(() async {
      // 必要字段非空验证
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

  /// 更新已有世界条目。
  ///
  /// [entry]：更新后的世界条目对象
  Future<void> updateWorldEntry(WorldEntry entry) {
    return _safe(
        () => _db.update(_db.worldEntries).replace(entry), 'updateWorldEntry');
  }

  /// 删除指定 ID 的世界条目。
  ///
  /// [id]：要删除的世界条目 ID
  Future<void> deleteWorldEntry(int id) {
    return _safe(() async {
      await (_db.delete(_db.worldEntries)..where((w) => w.id.equals(id))).go();
    }, 'deleteWorldEntry');
  }

  /// 删除指定角色的所有世界条目。
  ///
  /// [characterId]：角色 ID
  ///
  /// 通常在角色被删除时调用，确保无关联数据残留。
  Future<void> deleteWorldEntriesForCharacter(int characterId) {
    return _safe(() async {
      await (_db.delete(_db.worldEntries)
            ..where((w) => w.characterId.equals(characterId)))
          .go();
    }, 'deleteWorldEntriesForCharacter');
  }
}
