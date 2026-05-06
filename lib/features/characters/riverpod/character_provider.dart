/// 角色状态管理模块
///
/// 使用 Riverpod 状态管理框架管理角色的全局状态，
/// 包括角色列表的加载、增删改查、以及当前选中角色的跟踪。
/// 通过 [CharacterNotifier] 封装所有状态变更逻辑，
/// 并通过 [characterRepositoryProvider] 注入数据仓库依赖。

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:drift/drift.dart';
import 'package:huaben/core/database/database.dart';
import 'package:huaben/core/database/tables.dart';
import 'package:huaben/features/characters/data/character_repository.dart';

/// 角色列表的不可变状态对象
///
/// 持有当前全部角色列表、选中的角色引用以及加载状态标识。
/// 使用 [copyWith] 模式实现不可变数据更新，确保 Riverpod 能正确检测状态变化。
class CharacterListState {
  /// 当前已加载的全部角色列表
  final List<Character> characters;
  /// 当前被选中的角色，可能为 null 表示无选中
  final Character? selectedCharacter;
  /// 是否正在加载角色数据
  final bool isLoading;

  /// 构造角色列表状态
  ///
  /// [characters] 默认为空列表
  /// [selectedCharacter] 默认为 null
  /// [isLoading] 默认为 false
  const CharacterListState({
    this.characters = const [],
    this.selectedCharacter,
    this.isLoading = false,
  });

  /// 创建状态副本，仅替换指定字段
  ///
  /// 返回一个新的 [CharacterListState] 实例，
  /// 未提供的参数将沿用当前状态的值。
  /// 这是不可变数据模式的核心方法，保证状态更新的可追溯性。
  CharacterListState copyWith({
    List<Character>? characters,
    Character? selectedCharacter,
    bool? isLoading,
  }) {
    return CharacterListState(
      characters: characters ?? this.characters,
      selectedCharacter: selectedCharacter ?? this.selectedCharacter,
      isLoading: isLoading ?? this.isLoading,
    );
  }
}

/// 角色状态通知器
///
/// 继承自 [StateNotifier]，管理 [CharacterListState] 的全部变更。
/// 在构造时自动触发 [loadCharacters] 加载初始数据。
/// 所有异步写操作完成后都会重新加载角色列表以保证 UI 与数据源同步。
class CharacterNotifier extends StateNotifier<CharacterListState> {
  /// 数据仓库实例，用于执行底层 CRUD 操作
  final CharacterRepository _repo;

  /// 初始化通知器
  ///
  /// [repo] 角色数据仓库，通常由 Riverpod 自动注入。
  /// 构造完成后立即调用 [loadCharacters] 加载角色列表。
  CharacterNotifier(this._repo) : super(const CharacterListState()) {
    loadCharacters();
  }

  /// 从数据库加载全部角色
  ///
  /// 设置 isLoading 为 true 表示加载中，
  /// 加载完成后更新角色列表并自动选中第一个角色（若之前无选中）。
  Future<void> loadCharacters() async {
    state = state.copyWith(isLoading: true);
    final chars = await _repo.getAll();
    state = state.copyWith(
      characters: chars,
      isLoading: false,
      // 保留已有选中，否则默认选第一个角色
      selectedCharacter: state.selectedCharacter ?? (chars.isNotEmpty ? chars.first : null),
    );
  }

  /// 新增角色
  ///
  /// [name] 角色名称（必填）
  /// [personality] 人格描述（必填）
  /// [avatar] 头像 Emoji（可选）
  /// [expressionMap] 自定义情绪映射 JSON 字符串（可选）
  ///
  /// 插入成功后重新加载角色列表以同步 UI。
  Future<void> addCharacter({
    required String name,
    required String personality,
    String? avatar,
    String? expressionMap,
  }) async {
    await _repo.insert(CharactersCompanion.insert(
      name: name,
      personality: personality,
      // Value() 包装可选字段，用于区分"未提供"与"置为null"
      avatar: Value(avatar),
      expressionMap: Value(expressionMap),
    ));
    await loadCharacters();
  }

  /// 更新已有角色
  ///
  /// [character] 包含更新后数据的角色对象（需包含有效 id）。
  /// 更新成功后重新加载列表。
  Future<void> updateCharacter(Character character) async {
    await _repo.update(character);
    await loadCharacters();
  }

  /// 删除指定 ID 的角色
  ///
  /// [id] 要删除的角色数据库主键 ID。
  /// 如果删除的是当前选中角色，则清除选中状态。
  /// 删除后重新加载角色列表。
  Future<void> deleteCharacter(int id) async {
    await _repo.delete(id);
    // 若删除的正是当前选中角色，则清空选中
    if (state.selectedCharacter?.id == id) {
      state = state.copyWith(selectedCharacter: null);
    }
    await loadCharacters();
  }

  /// 设置当前选中角色
  ///
  /// [character] 要选中的角色对象。
  /// 此操作立即同步更新状态，无需数据库交互。
  void selectCharacter(Character character) {
    state = state.copyWith(selectedCharacter: character);
  }
}

/// 角色仓库提供者
///
/// 这是一个占位 Provider，实际依赖由应用顶层注入 [AppDatabase] 后覆盖。
/// 若未正确覆盖，调用时将抛出 [UnimplementedError]。
final characterRepositoryProvider = Provider<CharacterRepository>((ref) {
  throw UnimplementedError('Database must be provided');
});

/// 角色状态提供者
///
/// 使用 [StateNotifierProvider] 暴露 [CharacterNotifier] 和 [CharacterListState]，
/// 为 UI 层提供角色列表读写和选中状态管理能力。
/// 自动监听 [characterRepositoryProvider] 以获取仓库实例。
final characterProvider =
    StateNotifierProvider<CharacterNotifier, CharacterListState>((ref) {
  final repo = ref.watch(characterRepositoryProvider);
  return CharacterNotifier(repo);
});
