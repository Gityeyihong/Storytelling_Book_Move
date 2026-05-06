/// 数据库类定义文件（database.dart）
/// 使用 Drift 框架定义 AppDatabase 类，声明需要管理的表集合。
/// 通过 @DriftDatabase 注解指定表列表，Drift 代码生成器会生成对应的 _$AppDatabase 基类。
/// part 指令引入生成的 database.g.dart 文件，其中包含自动生成的数据库操作代码。

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'tables.dart';

/// 引入 Drift 代码生成器生成的代码文件
part 'database.g.dart';

/// 应用数据库类
/// 使用 @DriftDatabase 注解声明该数据库管理的表。
/// 继承自 _$AppDatabase（由 Drift 代码生成器自动生成）。
/// [Conversations] 对话表
/// [Characters] 角色表
/// [Messages] 消息表
/// [WorldEntries] 世界观条目表
@DriftDatabase(tables: [Conversations, Characters, Messages, WorldEntries])
class AppDatabase extends _$AppDatabase {
  /// 构造函数
  /// [e] 数据库执行器（QueryExecutor），如 NativeDatabase(SQLite) 或 WebDatabase
  /// 通过 super.e 将执行器传递给父类 _$AppDatabase
  AppDatabase(super.e);

  /// 数据库架构版本号
  /// 当表结构发生变化时需要递增此版本号，并编写相应的迁移策略
  @override
  int get schemaVersion => 1;
}
