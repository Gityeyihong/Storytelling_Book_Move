/// 角色数据仓库层
///
/// 封装对角色表的所有数据库操作，
/// 提供标准的 CRUD（增删改查）接口。
/// 作为数据源与业务逻辑之间的隔离层，
/// 使上层状态管理无需直接依赖 Drift 数据库实例。

import 'package:drift/drift.dart';
import 'package:huaben/core/database/database.dart';
import 'package:huaben/core/database/tables.dart';

/// 角色数据仓库
///
/// 持有 [AppDatabase] 实例，提供角色的增删改查操作。
/// 所有方法均为异步 Future 方法，基于 Drift ORM 框架执行 SQL 操作。
class CharacterRepository {
  /// Drift 数据库实例的引用
  final AppDatabase _db;

  /// 构造角色仓库
  ///
  /// [_db] 应用数据库实例，通常由依赖注入框架提供。
  CharacterRepository(this._db);

  /// 查询全部角色
  ///
  /// 返回数据库中所有角色记录，按默认排序。
  /// 返回类型为 [Future<List<Character>>]。
  Future<List<Character>> getAll() {
    return _db.select(_db.characters).get();
  }

  /// 根据 ID 查询单个角色
  ///
  /// [id] 角色的数据库主键 ID。
  /// 返回匹配的角色对象，若不存在则返回 null。
  Future<Character?> getById(int id) {
    // where 链式调用来构建 WHERE id = ? 查询条件
    return (_db.select(_db.characters)..where((t) => t.id.equals(id)))
        .getSingleOrNull();
  }

  /// 插入新角色记录
  ///
  /// [entry] 通过 [CharactersCompanion.insert] 构建的插入数据对象，
  /// 由 Drift 代码生成器自动生成，支持可选字段的 Value 包装。
  /// 返回新插入记录的 ID。
  Future<int> insert(CharactersCompanion entry) {
    return _db.into(_db.characters).insert(entry);
  }

  /// 更新已有角色记录
  ///
  /// [entry] 包含更新后完整数据的角色对象（必须含有效 id）。
  /// 返回 true 表示更新成功。
  Future<bool> update(Character entry) {
    return _db.update(_db.characters).replace(entry);
  }

  /// 删除指定 ID 的角色
  ///
  /// [id] 要删除的角色主键 ID。
  /// 返回受影响的行数（通常为 1 表示成功，0 表示未找到记录）。
  Future<int> delete(int id) {
    // where 条件过滤 + go() 执行删除操作
    return (_db.delete(_db.characters)..where((t) => t.id.equals(id))).go();
  }
}
