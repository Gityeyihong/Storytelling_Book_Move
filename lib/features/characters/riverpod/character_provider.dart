import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:drift/drift.dart';
import 'package:huaben/core/database/database.dart';
import 'package:huaben/core/database/tables.dart';
import 'package:huaben/features/characters/data/character_repository.dart';

class CharacterListState {
  final List<Character> characters;
  final Character? selectedCharacter;
  final bool isLoading;

  const CharacterListState({
    this.characters = const [],
    this.selectedCharacter,
    this.isLoading = false,
  });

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

class CharacterNotifier extends StateNotifier<CharacterListState> {
  final CharacterRepository _repo;

  CharacterNotifier(this._repo) : super(const CharacterListState()) {
    loadCharacters();
  }

  Future<void> loadCharacters() async {
    state = state.copyWith(isLoading: true);
    final chars = await _repo.getAll();
    state = state.copyWith(
      characters: chars,
      isLoading: false,
      selectedCharacter: state.selectedCharacter ?? (chars.isNotEmpty ? chars.first : null),
    );
  }

  Future<void> addCharacter({
    required String name,
    required String personality,
    String? avatar,
    String? expressionMap,
  }) async {
    await _repo.insert(CharactersCompanion.insert(
      name: name,
      personality: personality,
      avatar: Value(avatar),
      expressionMap: Value(expressionMap),
    ));
    await loadCharacters();
  }

  Future<void> updateCharacter(Character character) async {
    await _repo.update(character);
    await loadCharacters();
  }

  Future<void> deleteCharacter(int id) async {
    await _repo.delete(id);
    if (state.selectedCharacter?.id == id) {
      state = state.copyWith(selectedCharacter: null);
    }
    await loadCharacters();
  }

  void selectCharacter(Character character) {
    state = state.copyWith(selectedCharacter: character);
  }
}

final characterRepositoryProvider = Provider<CharacterRepository>((ref) {
  throw UnimplementedError('Database must be provided');
});

final characterProvider =
    StateNotifierProvider<CharacterNotifier, CharacterListState>((ref) {
  final repo = ref.watch(characterRepositoryProvider);
  return CharacterNotifier(repo);
});
