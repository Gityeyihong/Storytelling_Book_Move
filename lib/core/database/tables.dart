/// 数据库表定义文件（tables.dart）
/// 使用 Drift 框架定义 SQLite 数据库的四个核心表结构：
/// Conversations（对话）、Characters（角色）、Messages（消息）、WorldEntries（世界观条目）。
/// 每个表类继承自 Table，通过 getter 方法声明列及其类型和约束。

import 'package:drift/drift.dart';

/// 对话表
/// 存储每个对话会话的元数据，包括关联角色、场景状态、关系数据等。
class Conversations extends Table {
  /// 自增主键 ID
  IntColumn get id => integer().autoIncrement()();
  /// 对话标题，默认为"新对话"
  TextColumn get title => text().withDefault(const Constant('新对话'))();
  /// 关联的角色 ID，外键关联到 Characters 表
  IntColumn get characterId => integer()();
  /// 场景状态 JSON，包含地点(location)、时间(timeOfDay)、天气(weather)
  TextColumn get sceneState =>
      text().withDefault(const Constant('{"location":"未知","timeOfDay":"白天","weather":"晴朗"}'))();
  /// 关系数据 JSON，包含当前好感度(currentSentiment)和信任等级(trustLevel)
  TextColumn get relationshipData =>
      text().withDefault(const Constant('{"currentSentiment":0,"trustLevel":0}'))();
  /// 叙事阶段标记，如 introduction（引入）、development（发展）等
  TextColumn get narrativePhase =>
      text().withDefault(const Constant('introduction'))();
  /// 关键剧情亮点，以文本形式存储（可为 null）
  TextColumn get highlights => text().nullable()();
  /// 创建时间，默认为当前时间
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

/// 角色表
/// 存储自定义 AI 角色的基本信息，包括名称、头像、性格描述等。
class Characters extends Table {
  /// 自增主键 ID
  IntColumn get id => integer().autoIncrement()();
  /// 角色名称
  TextColumn get name => text()();
  /// 角色头像（Emoji 或图片路径，可为 null）
  TextColumn get avatar => text().nullable()();
  /// 角色性格描述，用于构建 AI 提示词
  TextColumn get personality => text()();
  /// 情绪-表情映射 JSON（可为 null），用于自定义情绪到 Emoji 的映射关系
  TextColumn get expressionMap => text().nullable()();
}

/// 消息表
/// 存储每条对话中的具体消息，包含角色、内容和时间戳。
class Messages extends Table {
  /// 自增主键 ID
  IntColumn get id => integer().autoIncrement()();
  /// 关联的对话 ID，外键关联到 Conversations 表
  IntColumn get conversationId => integer()();
  /// 消息角色，如 user（用户）、assistant（AI 助手）
  TextColumn get role => text()();
  /// 消息文本内容
  TextColumn get content => text()();
  /// 创建时间，默认为当前时间
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

/// 世界观条目表
/// 存储世界观设定中的规则/知识条目，支持关键词触发或条件触发。
class WorldEntries extends Table {
  /// 自增主键 ID
  IntColumn get id => integer().autoIncrement()();
  /// 关联的角色 ID，外键关联到 Characters 表
  IntColumn get characterId => integer()();
  /// 条目标题/键名，用于显示和检索
  TextColumn get key => text()();
  /// 条目详细信息内容
  TextColumn get content => text()();
  /// 触发模式，默认为 keyword（关键词触发），可扩展为其他模式
  TextColumn get triggerMode =>
      text().withDefault(const Constant('keyword'))();
  /// 触发条件（可为 null），如关键词字符串
  TextColumn get condition => text().nullable()();
  /// 是否激活，默认为 true
  BoolColumn get active => boolean().withDefault(const Constant(true))();
}
