import 'package:drift/drift.dart';
import 'package:huaben/core/database/database.dart';
import 'package:huaben/core/database/tables.dart';

class CharacterRepository {
  final AppDatabase _db;

  CharacterRepository(this._db);

  Future<List<Character>> getAll() {
    return _db.select(_db.characters).get();
  }

  Future<Character?> getById(int id) {
    return (_db.select(_db.characters)..where((t) => t.id.equals(id)))
        .getSingleOrNull();
  }

  Future<int> insert(CharactersCompanion entry) {
    return _db.into(_db.characters).insert(entry);
  }

  Future<bool> update(Character entry) {
    return _db.update(_db.characters).replace(entry);
  }

  Future<int> delete(int id) {
    return (_db.delete(_db.characters)..where((t) => t.id.equals(id))).go();
  }
}
