import 'package:drift/drift.dart';

class Conversations extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get title => text().withDefault(const Constant('新对话'))();
  IntColumn get characterId => integer()();
  TextColumn get sceneState =>
      text().withDefault(const Constant('{"location":"未知","timeOfDay":"白天","weather":"晴朗"}'))();
  TextColumn get relationshipData =>
      text().withDefault(const Constant('{"currentSentiment":0,"trustLevel":0}'))();
  TextColumn get narrativePhase =>
      text().withDefault(const Constant('introduction'))();
  TextColumn get highlights => text().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

class Characters extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  TextColumn get avatar => text().nullable()();
  TextColumn get personality => text()();
  TextColumn get expressionMap => text().nullable()();
}

class Messages extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get conversationId => integer()();
  TextColumn get role => text()();
  TextColumn get content => text()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

class WorldEntries extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get characterId => integer()();
  TextColumn get key => text()();
  TextColumn get content => text()();
  TextColumn get triggerMode =>
      text().withDefault(const Constant('keyword'))();
  TextColumn get condition => text().nullable()();
  BoolColumn get active => boolean().withDefault(const Constant(true))();
}
