// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'database.dart';

// ignore_for_file: type=lint
class $ConversationsTable extends Conversations
    with TableInfo<$ConversationsTable, Conversation> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ConversationsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
      'id', aliasedName, false,
      hasAutoIncrement: true,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'));
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
      'title', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('新对话'));
  static const VerificationMeta _characterIdMeta =
      const VerificationMeta('characterId');
  @override
  late final GeneratedColumn<int> characterId = GeneratedColumn<int>(
      'character_id', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _sceneStateMeta =
      const VerificationMeta('sceneState');
  @override
  late final GeneratedColumn<String> sceneState = GeneratedColumn<String>(
      'scene_state', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue:
          const Constant('{"location":"未知","timeOfDay":"白天","weather":"晴朗"}'));
  static const VerificationMeta _relationshipDataMeta =
      const VerificationMeta('relationshipData');
  @override
  late final GeneratedColumn<String> relationshipData = GeneratedColumn<String>(
      'relationship_data', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('{"currentSentiment":0,"trustLevel":0}'));
  static const VerificationMeta _narrativePhaseMeta =
      const VerificationMeta('narrativePhase');
  @override
  late final GeneratedColumn<String> narrativePhase = GeneratedColumn<String>(
      'narrative_phase', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('introduction'));
  static const VerificationMeta _highlightsMeta =
      const VerificationMeta('highlights');
  @override
  late final GeneratedColumn<String> highlights = GeneratedColumn<String>(
      'highlights', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _createdAtMeta =
      const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
      'created_at', aliasedName, false,
      type: DriftSqlType.dateTime,
      requiredDuringInsert: false,
      defaultValue: currentDateAndTime);
  @override
  List<GeneratedColumn> get $columns => [
        id,
        title,
        characterId,
        sceneState,
        relationshipData,
        narrativePhase,
        highlights,
        createdAt
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'conversations';
  @override
  VerificationContext validateIntegrity(Insertable<Conversation> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('title')) {
      context.handle(
          _titleMeta, title.isAcceptableOrUnknown(data['title']!, _titleMeta));
    }
    if (data.containsKey('character_id')) {
      context.handle(
          _characterIdMeta,
          characterId.isAcceptableOrUnknown(
              data['character_id']!, _characterIdMeta));
    } else if (isInserting) {
      context.missing(_characterIdMeta);
    }
    if (data.containsKey('scene_state')) {
      context.handle(
          _sceneStateMeta,
          sceneState.isAcceptableOrUnknown(
              data['scene_state']!, _sceneStateMeta));
    }
    if (data.containsKey('relationship_data')) {
      context.handle(
          _relationshipDataMeta,
          relationshipData.isAcceptableOrUnknown(
              data['relationship_data']!, _relationshipDataMeta));
    }
    if (data.containsKey('narrative_phase')) {
      context.handle(
          _narrativePhaseMeta,
          narrativePhase.isAcceptableOrUnknown(
              data['narrative_phase']!, _narrativePhaseMeta));
    }
    if (data.containsKey('highlights')) {
      context.handle(
          _highlightsMeta,
          highlights.isAcceptableOrUnknown(
              data['highlights']!, _highlightsMeta));
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta,
          createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Conversation map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Conversation(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      title: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}title'])!,
      characterId: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}character_id'])!,
      sceneState: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}scene_state'])!,
      relationshipData: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}relationship_data'])!,
      narrativePhase: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}narrative_phase'])!,
      highlights: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}highlights']),
      createdAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}created_at'])!,
    );
  }

  @override
  $ConversationsTable createAlias(String alias) {
    return $ConversationsTable(attachedDatabase, alias);
  }
}

class Conversation extends DataClass implements Insertable<Conversation> {
  final int id;
  final String title;
  final int characterId;
  final String sceneState;
  final String relationshipData;
  final String narrativePhase;
  final String? highlights;
  final DateTime createdAt;
  const Conversation(
      {required this.id,
      required this.title,
      required this.characterId,
      required this.sceneState,
      required this.relationshipData,
      required this.narrativePhase,
      this.highlights,
      required this.createdAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['title'] = Variable<String>(title);
    map['character_id'] = Variable<int>(characterId);
    map['scene_state'] = Variable<String>(sceneState);
    map['relationship_data'] = Variable<String>(relationshipData);
    map['narrative_phase'] = Variable<String>(narrativePhase);
    if (!nullToAbsent || highlights != null) {
      map['highlights'] = Variable<String>(highlights);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  ConversationsCompanion toCompanion(bool nullToAbsent) {
    return ConversationsCompanion(
      id: Value(id),
      title: Value(title),
      characterId: Value(characterId),
      sceneState: Value(sceneState),
      relationshipData: Value(relationshipData),
      narrativePhase: Value(narrativePhase),
      highlights: highlights == null && nullToAbsent
          ? const Value.absent()
          : Value(highlights),
      createdAt: Value(createdAt),
    );
  }

  factory Conversation.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Conversation(
      id: serializer.fromJson<int>(json['id']),
      title: serializer.fromJson<String>(json['title']),
      characterId: serializer.fromJson<int>(json['characterId']),
      sceneState: serializer.fromJson<String>(json['sceneState']),
      relationshipData: serializer.fromJson<String>(json['relationshipData']),
      narrativePhase: serializer.fromJson<String>(json['narrativePhase']),
      highlights: serializer.fromJson<String?>(json['highlights']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'title': serializer.toJson<String>(title),
      'characterId': serializer.toJson<int>(characterId),
      'sceneState': serializer.toJson<String>(sceneState),
      'relationshipData': serializer.toJson<String>(relationshipData),
      'narrativePhase': serializer.toJson<String>(narrativePhase),
      'highlights': serializer.toJson<String?>(highlights),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  Conversation copyWith(
          {int? id,
          String? title,
          int? characterId,
          String? sceneState,
          String? relationshipData,
          String? narrativePhase,
          Value<String?> highlights = const Value.absent(),
          DateTime? createdAt}) =>
      Conversation(
        id: id ?? this.id,
        title: title ?? this.title,
        characterId: characterId ?? this.characterId,
        sceneState: sceneState ?? this.sceneState,
        relationshipData: relationshipData ?? this.relationshipData,
        narrativePhase: narrativePhase ?? this.narrativePhase,
        highlights: highlights.present ? highlights.value : this.highlights,
        createdAt: createdAt ?? this.createdAt,
      );
  Conversation copyWithCompanion(ConversationsCompanion data) {
    return Conversation(
      id: data.id.present ? data.id.value : this.id,
      title: data.title.present ? data.title.value : this.title,
      characterId:
          data.characterId.present ? data.characterId.value : this.characterId,
      sceneState:
          data.sceneState.present ? data.sceneState.value : this.sceneState,
      relationshipData: data.relationshipData.present
          ? data.relationshipData.value
          : this.relationshipData,
      narrativePhase: data.narrativePhase.present
          ? data.narrativePhase.value
          : this.narrativePhase,
      highlights:
          data.highlights.present ? data.highlights.value : this.highlights,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Conversation(')
          ..write('id: $id, ')
          ..write('title: $title, ')
          ..write('characterId: $characterId, ')
          ..write('sceneState: $sceneState, ')
          ..write('relationshipData: $relationshipData, ')
          ..write('narrativePhase: $narrativePhase, ')
          ..write('highlights: $highlights, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, title, characterId, sceneState,
      relationshipData, narrativePhase, highlights, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Conversation &&
          other.id == this.id &&
          other.title == this.title &&
          other.characterId == this.characterId &&
          other.sceneState == this.sceneState &&
          other.relationshipData == this.relationshipData &&
          other.narrativePhase == this.narrativePhase &&
          other.highlights == this.highlights &&
          other.createdAt == this.createdAt);
}

class ConversationsCompanion extends UpdateCompanion<Conversation> {
  final Value<int> id;
  final Value<String> title;
  final Value<int> characterId;
  final Value<String> sceneState;
  final Value<String> relationshipData;
  final Value<String> narrativePhase;
  final Value<String?> highlights;
  final Value<DateTime> createdAt;
  const ConversationsCompanion({
    this.id = const Value.absent(),
    this.title = const Value.absent(),
    this.characterId = const Value.absent(),
    this.sceneState = const Value.absent(),
    this.relationshipData = const Value.absent(),
    this.narrativePhase = const Value.absent(),
    this.highlights = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  ConversationsCompanion.insert({
    this.id = const Value.absent(),
    this.title = const Value.absent(),
    required int characterId,
    this.sceneState = const Value.absent(),
    this.relationshipData = const Value.absent(),
    this.narrativePhase = const Value.absent(),
    this.highlights = const Value.absent(),
    this.createdAt = const Value.absent(),
  }) : characterId = Value(characterId);
  static Insertable<Conversation> custom({
    Expression<int>? id,
    Expression<String>? title,
    Expression<int>? characterId,
    Expression<String>? sceneState,
    Expression<String>? relationshipData,
    Expression<String>? narrativePhase,
    Expression<String>? highlights,
    Expression<DateTime>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (title != null) 'title': title,
      if (characterId != null) 'character_id': characterId,
      if (sceneState != null) 'scene_state': sceneState,
      if (relationshipData != null) 'relationship_data': relationshipData,
      if (narrativePhase != null) 'narrative_phase': narrativePhase,
      if (highlights != null) 'highlights': highlights,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  ConversationsCompanion copyWith(
      {Value<int>? id,
      Value<String>? title,
      Value<int>? characterId,
      Value<String>? sceneState,
      Value<String>? relationshipData,
      Value<String>? narrativePhase,
      Value<String?>? highlights,
      Value<DateTime>? createdAt}) {
    return ConversationsCompanion(
      id: id ?? this.id,
      title: title ?? this.title,
      characterId: characterId ?? this.characterId,
      sceneState: sceneState ?? this.sceneState,
      relationshipData: relationshipData ?? this.relationshipData,
      narrativePhase: narrativePhase ?? this.narrativePhase,
      highlights: highlights ?? this.highlights,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (characterId.present) {
      map['character_id'] = Variable<int>(characterId.value);
    }
    if (sceneState.present) {
      map['scene_state'] = Variable<String>(sceneState.value);
    }
    if (relationshipData.present) {
      map['relationship_data'] = Variable<String>(relationshipData.value);
    }
    if (narrativePhase.present) {
      map['narrative_phase'] = Variable<String>(narrativePhase.value);
    }
    if (highlights.present) {
      map['highlights'] = Variable<String>(highlights.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ConversationsCompanion(')
          ..write('id: $id, ')
          ..write('title: $title, ')
          ..write('characterId: $characterId, ')
          ..write('sceneState: $sceneState, ')
          ..write('relationshipData: $relationshipData, ')
          ..write('narrativePhase: $narrativePhase, ')
          ..write('highlights: $highlights, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

class $CharactersTable extends Characters
    with TableInfo<$CharactersTable, Character> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CharactersTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
      'id', aliasedName, false,
      hasAutoIncrement: true,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'));
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
      'name', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _avatarMeta = const VerificationMeta('avatar');
  @override
  late final GeneratedColumn<String> avatar = GeneratedColumn<String>(
      'avatar', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _personalityMeta =
      const VerificationMeta('personality');
  @override
  late final GeneratedColumn<String> personality = GeneratedColumn<String>(
      'personality', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _expressionMapMeta =
      const VerificationMeta('expressionMap');
  @override
  late final GeneratedColumn<String> expressionMap = GeneratedColumn<String>(
      'expression_map', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  @override
  List<GeneratedColumn> get $columns =>
      [id, name, avatar, personality, expressionMap];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'characters';
  @override
  VerificationContext validateIntegrity(Insertable<Character> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('name')) {
      context.handle(
          _nameMeta, name.isAcceptableOrUnknown(data['name']!, _nameMeta));
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('avatar')) {
      context.handle(_avatarMeta,
          avatar.isAcceptableOrUnknown(data['avatar']!, _avatarMeta));
    }
    if (data.containsKey('personality')) {
      context.handle(
          _personalityMeta,
          personality.isAcceptableOrUnknown(
              data['personality']!, _personalityMeta));
    } else if (isInserting) {
      context.missing(_personalityMeta);
    }
    if (data.containsKey('expression_map')) {
      context.handle(
          _expressionMapMeta,
          expressionMap.isAcceptableOrUnknown(
              data['expression_map']!, _expressionMapMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Character map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Character(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      name: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}name'])!,
      avatar: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}avatar']),
      personality: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}personality'])!,
      expressionMap: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}expression_map']),
    );
  }

  @override
  $CharactersTable createAlias(String alias) {
    return $CharactersTable(attachedDatabase, alias);
  }
}

class Character extends DataClass implements Insertable<Character> {
  final int id;
  final String name;
  final String? avatar;
  final String personality;
  final String? expressionMap;
  const Character(
      {required this.id,
      required this.name,
      this.avatar,
      required this.personality,
      this.expressionMap});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['name'] = Variable<String>(name);
    if (!nullToAbsent || avatar != null) {
      map['avatar'] = Variable<String>(avatar);
    }
    map['personality'] = Variable<String>(personality);
    if (!nullToAbsent || expressionMap != null) {
      map['expression_map'] = Variable<String>(expressionMap);
    }
    return map;
  }

  CharactersCompanion toCompanion(bool nullToAbsent) {
    return CharactersCompanion(
      id: Value(id),
      name: Value(name),
      avatar:
          avatar == null && nullToAbsent ? const Value.absent() : Value(avatar),
      personality: Value(personality),
      expressionMap: expressionMap == null && nullToAbsent
          ? const Value.absent()
          : Value(expressionMap),
    );
  }

  factory Character.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Character(
      id: serializer.fromJson<int>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      avatar: serializer.fromJson<String?>(json['avatar']),
      personality: serializer.fromJson<String>(json['personality']),
      expressionMap: serializer.fromJson<String?>(json['expressionMap']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'name': serializer.toJson<String>(name),
      'avatar': serializer.toJson<String?>(avatar),
      'personality': serializer.toJson<String>(personality),
      'expressionMap': serializer.toJson<String?>(expressionMap),
    };
  }

  Character copyWith(
          {int? id,
          String? name,
          Value<String?> avatar = const Value.absent(),
          String? personality,
          Value<String?> expressionMap = const Value.absent()}) =>
      Character(
        id: id ?? this.id,
        name: name ?? this.name,
        avatar: avatar.present ? avatar.value : this.avatar,
        personality: personality ?? this.personality,
        expressionMap:
            expressionMap.present ? expressionMap.value : this.expressionMap,
      );
  Character copyWithCompanion(CharactersCompanion data) {
    return Character(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      avatar: data.avatar.present ? data.avatar.value : this.avatar,
      personality:
          data.personality.present ? data.personality.value : this.personality,
      expressionMap: data.expressionMap.present
          ? data.expressionMap.value
          : this.expressionMap,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Character(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('avatar: $avatar, ')
          ..write('personality: $personality, ')
          ..write('expressionMap: $expressionMap')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, name, avatar, personality, expressionMap);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Character &&
          other.id == this.id &&
          other.name == this.name &&
          other.avatar == this.avatar &&
          other.personality == this.personality &&
          other.expressionMap == this.expressionMap);
}

class CharactersCompanion extends UpdateCompanion<Character> {
  final Value<int> id;
  final Value<String> name;
  final Value<String?> avatar;
  final Value<String> personality;
  final Value<String?> expressionMap;
  const CharactersCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.avatar = const Value.absent(),
    this.personality = const Value.absent(),
    this.expressionMap = const Value.absent(),
  });
  CharactersCompanion.insert({
    this.id = const Value.absent(),
    required String name,
    this.avatar = const Value.absent(),
    required String personality,
    this.expressionMap = const Value.absent(),
  })  : name = Value(name),
        personality = Value(personality);
  static Insertable<Character> custom({
    Expression<int>? id,
    Expression<String>? name,
    Expression<String>? avatar,
    Expression<String>? personality,
    Expression<String>? expressionMap,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (avatar != null) 'avatar': avatar,
      if (personality != null) 'personality': personality,
      if (expressionMap != null) 'expression_map': expressionMap,
    });
  }

  CharactersCompanion copyWith(
      {Value<int>? id,
      Value<String>? name,
      Value<String?>? avatar,
      Value<String>? personality,
      Value<String?>? expressionMap}) {
    return CharactersCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      avatar: avatar ?? this.avatar,
      personality: personality ?? this.personality,
      expressionMap: expressionMap ?? this.expressionMap,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (avatar.present) {
      map['avatar'] = Variable<String>(avatar.value);
    }
    if (personality.present) {
      map['personality'] = Variable<String>(personality.value);
    }
    if (expressionMap.present) {
      map['expression_map'] = Variable<String>(expressionMap.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CharactersCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('avatar: $avatar, ')
          ..write('personality: $personality, ')
          ..write('expressionMap: $expressionMap')
          ..write(')'))
        .toString();
  }
}

class $MessagesTable extends Messages with TableInfo<$MessagesTable, Message> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MessagesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
      'id', aliasedName, false,
      hasAutoIncrement: true,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'));
  static const VerificationMeta _conversationIdMeta =
      const VerificationMeta('conversationId');
  @override
  late final GeneratedColumn<int> conversationId = GeneratedColumn<int>(
      'conversation_id', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _roleMeta = const VerificationMeta('role');
  @override
  late final GeneratedColumn<String> role = GeneratedColumn<String>(
      'role', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _contentMeta =
      const VerificationMeta('content');
  @override
  late final GeneratedColumn<String> content = GeneratedColumn<String>(
      'content', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _createdAtMeta =
      const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
      'created_at', aliasedName, false,
      type: DriftSqlType.dateTime,
      requiredDuringInsert: false,
      defaultValue: currentDateAndTime);
  @override
  List<GeneratedColumn> get $columns =>
      [id, conversationId, role, content, createdAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'messages';
  @override
  VerificationContext validateIntegrity(Insertable<Message> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('conversation_id')) {
      context.handle(
          _conversationIdMeta,
          conversationId.isAcceptableOrUnknown(
              data['conversation_id']!, _conversationIdMeta));
    } else if (isInserting) {
      context.missing(_conversationIdMeta);
    }
    if (data.containsKey('role')) {
      context.handle(
          _roleMeta, role.isAcceptableOrUnknown(data['role']!, _roleMeta));
    } else if (isInserting) {
      context.missing(_roleMeta);
    }
    if (data.containsKey('content')) {
      context.handle(_contentMeta,
          content.isAcceptableOrUnknown(data['content']!, _contentMeta));
    } else if (isInserting) {
      context.missing(_contentMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta,
          createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Message map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Message(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      conversationId: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}conversation_id'])!,
      role: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}role'])!,
      content: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}content'])!,
      createdAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}created_at'])!,
    );
  }

  @override
  $MessagesTable createAlias(String alias) {
    return $MessagesTable(attachedDatabase, alias);
  }
}

class Message extends DataClass implements Insertable<Message> {
  final int id;
  final int conversationId;
  final String role;
  final String content;
  final DateTime createdAt;
  const Message(
      {required this.id,
      required this.conversationId,
      required this.role,
      required this.content,
      required this.createdAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['conversation_id'] = Variable<int>(conversationId);
    map['role'] = Variable<String>(role);
    map['content'] = Variable<String>(content);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  MessagesCompanion toCompanion(bool nullToAbsent) {
    return MessagesCompanion(
      id: Value(id),
      conversationId: Value(conversationId),
      role: Value(role),
      content: Value(content),
      createdAt: Value(createdAt),
    );
  }

  factory Message.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Message(
      id: serializer.fromJson<int>(json['id']),
      conversationId: serializer.fromJson<int>(json['conversationId']),
      role: serializer.fromJson<String>(json['role']),
      content: serializer.fromJson<String>(json['content']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'conversationId': serializer.toJson<int>(conversationId),
      'role': serializer.toJson<String>(role),
      'content': serializer.toJson<String>(content),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  Message copyWith(
          {int? id,
          int? conversationId,
          String? role,
          String? content,
          DateTime? createdAt}) =>
      Message(
        id: id ?? this.id,
        conversationId: conversationId ?? this.conversationId,
        role: role ?? this.role,
        content: content ?? this.content,
        createdAt: createdAt ?? this.createdAt,
      );
  Message copyWithCompanion(MessagesCompanion data) {
    return Message(
      id: data.id.present ? data.id.value : this.id,
      conversationId: data.conversationId.present
          ? data.conversationId.value
          : this.conversationId,
      role: data.role.present ? data.role.value : this.role,
      content: data.content.present ? data.content.value : this.content,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Message(')
          ..write('id: $id, ')
          ..write('conversationId: $conversationId, ')
          ..write('role: $role, ')
          ..write('content: $content, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, conversationId, role, content, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Message &&
          other.id == this.id &&
          other.conversationId == this.conversationId &&
          other.role == this.role &&
          other.content == this.content &&
          other.createdAt == this.createdAt);
}

class MessagesCompanion extends UpdateCompanion<Message> {
  final Value<int> id;
  final Value<int> conversationId;
  final Value<String> role;
  final Value<String> content;
  final Value<DateTime> createdAt;
  const MessagesCompanion({
    this.id = const Value.absent(),
    this.conversationId = const Value.absent(),
    this.role = const Value.absent(),
    this.content = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  MessagesCompanion.insert({
    this.id = const Value.absent(),
    required int conversationId,
    required String role,
    required String content,
    this.createdAt = const Value.absent(),
  })  : conversationId = Value(conversationId),
        role = Value(role),
        content = Value(content);
  static Insertable<Message> custom({
    Expression<int>? id,
    Expression<int>? conversationId,
    Expression<String>? role,
    Expression<String>? content,
    Expression<DateTime>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (conversationId != null) 'conversation_id': conversationId,
      if (role != null) 'role': role,
      if (content != null) 'content': content,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  MessagesCompanion copyWith(
      {Value<int>? id,
      Value<int>? conversationId,
      Value<String>? role,
      Value<String>? content,
      Value<DateTime>? createdAt}) {
    return MessagesCompanion(
      id: id ?? this.id,
      conversationId: conversationId ?? this.conversationId,
      role: role ?? this.role,
      content: content ?? this.content,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (conversationId.present) {
      map['conversation_id'] = Variable<int>(conversationId.value);
    }
    if (role.present) {
      map['role'] = Variable<String>(role.value);
    }
    if (content.present) {
      map['content'] = Variable<String>(content.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MessagesCompanion(')
          ..write('id: $id, ')
          ..write('conversationId: $conversationId, ')
          ..write('role: $role, ')
          ..write('content: $content, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

class $WorldEntriesTable extends WorldEntries
    with TableInfo<$WorldEntriesTable, WorldEntry> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $WorldEntriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
      'id', aliasedName, false,
      hasAutoIncrement: true,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'));
  static const VerificationMeta _characterIdMeta =
      const VerificationMeta('characterId');
  @override
  late final GeneratedColumn<int> characterId = GeneratedColumn<int>(
      'character_id', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _keyMeta = const VerificationMeta('key');
  @override
  late final GeneratedColumn<String> key = GeneratedColumn<String>(
      'key', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _contentMeta =
      const VerificationMeta('content');
  @override
  late final GeneratedColumn<String> content = GeneratedColumn<String>(
      'content', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _triggerModeMeta =
      const VerificationMeta('triggerMode');
  @override
  late final GeneratedColumn<String> triggerMode = GeneratedColumn<String>(
      'trigger_mode', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('keyword'));
  static const VerificationMeta _conditionMeta =
      const VerificationMeta('condition');
  @override
  late final GeneratedColumn<String> condition = GeneratedColumn<String>(
      'condition', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _activeMeta = const VerificationMeta('active');
  @override
  late final GeneratedColumn<bool> active = GeneratedColumn<bool>(
      'active', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('CHECK ("active" IN (0, 1))'),
      defaultValue: const Constant(true));
  @override
  List<GeneratedColumn> get $columns =>
      [id, characterId, key, content, triggerMode, condition, active];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'world_entries';
  @override
  VerificationContext validateIntegrity(Insertable<WorldEntry> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('character_id')) {
      context.handle(
          _characterIdMeta,
          characterId.isAcceptableOrUnknown(
              data['character_id']!, _characterIdMeta));
    } else if (isInserting) {
      context.missing(_characterIdMeta);
    }
    if (data.containsKey('key')) {
      context.handle(
          _keyMeta, key.isAcceptableOrUnknown(data['key']!, _keyMeta));
    } else if (isInserting) {
      context.missing(_keyMeta);
    }
    if (data.containsKey('content')) {
      context.handle(_contentMeta,
          content.isAcceptableOrUnknown(data['content']!, _contentMeta));
    } else if (isInserting) {
      context.missing(_contentMeta);
    }
    if (data.containsKey('trigger_mode')) {
      context.handle(
          _triggerModeMeta,
          triggerMode.isAcceptableOrUnknown(
              data['trigger_mode']!, _triggerModeMeta));
    }
    if (data.containsKey('condition')) {
      context.handle(_conditionMeta,
          condition.isAcceptableOrUnknown(data['condition']!, _conditionMeta));
    }
    if (data.containsKey('active')) {
      context.handle(_activeMeta,
          active.isAcceptableOrUnknown(data['active']!, _activeMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  WorldEntry map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return WorldEntry(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      characterId: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}character_id'])!,
      key: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}key'])!,
      content: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}content'])!,
      triggerMode: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}trigger_mode'])!,
      condition: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}condition']),
      active: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}active'])!,
    );
  }

  @override
  $WorldEntriesTable createAlias(String alias) {
    return $WorldEntriesTable(attachedDatabase, alias);
  }
}

class WorldEntry extends DataClass implements Insertable<WorldEntry> {
  final int id;
  final int characterId;
  final String key;
  final String content;
  final String triggerMode;
  final String? condition;
  final bool active;
  const WorldEntry(
      {required this.id,
      required this.characterId,
      required this.key,
      required this.content,
      required this.triggerMode,
      this.condition,
      required this.active});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['character_id'] = Variable<int>(characterId);
    map['key'] = Variable<String>(key);
    map['content'] = Variable<String>(content);
    map['trigger_mode'] = Variable<String>(triggerMode);
    if (!nullToAbsent || condition != null) {
      map['condition'] = Variable<String>(condition);
    }
    map['active'] = Variable<bool>(active);
    return map;
  }

  WorldEntriesCompanion toCompanion(bool nullToAbsent) {
    return WorldEntriesCompanion(
      id: Value(id),
      characterId: Value(characterId),
      key: Value(key),
      content: Value(content),
      triggerMode: Value(triggerMode),
      condition: condition == null && nullToAbsent
          ? const Value.absent()
          : Value(condition),
      active: Value(active),
    );
  }

  factory WorldEntry.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return WorldEntry(
      id: serializer.fromJson<int>(json['id']),
      characterId: serializer.fromJson<int>(json['characterId']),
      key: serializer.fromJson<String>(json['key']),
      content: serializer.fromJson<String>(json['content']),
      triggerMode: serializer.fromJson<String>(json['triggerMode']),
      condition: serializer.fromJson<String?>(json['condition']),
      active: serializer.fromJson<bool>(json['active']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'characterId': serializer.toJson<int>(characterId),
      'key': serializer.toJson<String>(key),
      'content': serializer.toJson<String>(content),
      'triggerMode': serializer.toJson<String>(triggerMode),
      'condition': serializer.toJson<String?>(condition),
      'active': serializer.toJson<bool>(active),
    };
  }

  WorldEntry copyWith(
          {int? id,
          int? characterId,
          String? key,
          String? content,
          String? triggerMode,
          Value<String?> condition = const Value.absent(),
          bool? active}) =>
      WorldEntry(
        id: id ?? this.id,
        characterId: characterId ?? this.characterId,
        key: key ?? this.key,
        content: content ?? this.content,
        triggerMode: triggerMode ?? this.triggerMode,
        condition: condition.present ? condition.value : this.condition,
        active: active ?? this.active,
      );
  WorldEntry copyWithCompanion(WorldEntriesCompanion data) {
    return WorldEntry(
      id: data.id.present ? data.id.value : this.id,
      characterId:
          data.characterId.present ? data.characterId.value : this.characterId,
      key: data.key.present ? data.key.value : this.key,
      content: data.content.present ? data.content.value : this.content,
      triggerMode:
          data.triggerMode.present ? data.triggerMode.value : this.triggerMode,
      condition: data.condition.present ? data.condition.value : this.condition,
      active: data.active.present ? data.active.value : this.active,
    );
  }

  @override
  String toString() {
    return (StringBuffer('WorldEntry(')
          ..write('id: $id, ')
          ..write('characterId: $characterId, ')
          ..write('key: $key, ')
          ..write('content: $content, ')
          ..write('triggerMode: $triggerMode, ')
          ..write('condition: $condition, ')
          ..write('active: $active')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
      id, characterId, key, content, triggerMode, condition, active);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is WorldEntry &&
          other.id == this.id &&
          other.characterId == this.characterId &&
          other.key == this.key &&
          other.content == this.content &&
          other.triggerMode == this.triggerMode &&
          other.condition == this.condition &&
          other.active == this.active);
}

class WorldEntriesCompanion extends UpdateCompanion<WorldEntry> {
  final Value<int> id;
  final Value<int> characterId;
  final Value<String> key;
  final Value<String> content;
  final Value<String> triggerMode;
  final Value<String?> condition;
  final Value<bool> active;
  const WorldEntriesCompanion({
    this.id = const Value.absent(),
    this.characterId = const Value.absent(),
    this.key = const Value.absent(),
    this.content = const Value.absent(),
    this.triggerMode = const Value.absent(),
    this.condition = const Value.absent(),
    this.active = const Value.absent(),
  });
  WorldEntriesCompanion.insert({
    this.id = const Value.absent(),
    required int characterId,
    required String key,
    required String content,
    this.triggerMode = const Value.absent(),
    this.condition = const Value.absent(),
    this.active = const Value.absent(),
  })  : characterId = Value(characterId),
        key = Value(key),
        content = Value(content);
  static Insertable<WorldEntry> custom({
    Expression<int>? id,
    Expression<int>? characterId,
    Expression<String>? key,
    Expression<String>? content,
    Expression<String>? triggerMode,
    Expression<String>? condition,
    Expression<bool>? active,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (characterId != null) 'character_id': characterId,
      if (key != null) 'key': key,
      if (content != null) 'content': content,
      if (triggerMode != null) 'trigger_mode': triggerMode,
      if (condition != null) 'condition': condition,
      if (active != null) 'active': active,
    });
  }

  WorldEntriesCompanion copyWith(
      {Value<int>? id,
      Value<int>? characterId,
      Value<String>? key,
      Value<String>? content,
      Value<String>? triggerMode,
      Value<String?>? condition,
      Value<bool>? active}) {
    return WorldEntriesCompanion(
      id: id ?? this.id,
      characterId: characterId ?? this.characterId,
      key: key ?? this.key,
      content: content ?? this.content,
      triggerMode: triggerMode ?? this.triggerMode,
      condition: condition ?? this.condition,
      active: active ?? this.active,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (characterId.present) {
      map['character_id'] = Variable<int>(characterId.value);
    }
    if (key.present) {
      map['key'] = Variable<String>(key.value);
    }
    if (content.present) {
      map['content'] = Variable<String>(content.value);
    }
    if (triggerMode.present) {
      map['trigger_mode'] = Variable<String>(triggerMode.value);
    }
    if (condition.present) {
      map['condition'] = Variable<String>(condition.value);
    }
    if (active.present) {
      map['active'] = Variable<bool>(active.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('WorldEntriesCompanion(')
          ..write('id: $id, ')
          ..write('characterId: $characterId, ')
          ..write('key: $key, ')
          ..write('content: $content, ')
          ..write('triggerMode: $triggerMode, ')
          ..write('condition: $condition, ')
          ..write('active: $active')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $ConversationsTable conversations = $ConversationsTable(this);
  late final $CharactersTable characters = $CharactersTable(this);
  late final $MessagesTable messages = $MessagesTable(this);
  late final $WorldEntriesTable worldEntries = $WorldEntriesTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities =>
      [conversations, characters, messages, worldEntries];
}

typedef $$ConversationsTableCreateCompanionBuilder = ConversationsCompanion
    Function({
  Value<int> id,
  Value<String> title,
  required int characterId,
  Value<String> sceneState,
  Value<String> relationshipData,
  Value<String> narrativePhase,
  Value<String?> highlights,
  Value<DateTime> createdAt,
});
typedef $$ConversationsTableUpdateCompanionBuilder = ConversationsCompanion
    Function({
  Value<int> id,
  Value<String> title,
  Value<int> characterId,
  Value<String> sceneState,
  Value<String> relationshipData,
  Value<String> narrativePhase,
  Value<String?> highlights,
  Value<DateTime> createdAt,
});

class $$ConversationsTableFilterComposer
    extends Composer<_$AppDatabase, $ConversationsTable> {
  $$ConversationsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get title => $composableBuilder(
      column: $table.title, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get characterId => $composableBuilder(
      column: $table.characterId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get sceneState => $composableBuilder(
      column: $table.sceneState, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get relationshipData => $composableBuilder(
      column: $table.relationshipData,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get narrativePhase => $composableBuilder(
      column: $table.narrativePhase,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get highlights => $composableBuilder(
      column: $table.highlights, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnFilters(column));
}

class $$ConversationsTableOrderingComposer
    extends Composer<_$AppDatabase, $ConversationsTable> {
  $$ConversationsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get title => $composableBuilder(
      column: $table.title, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get characterId => $composableBuilder(
      column: $table.characterId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get sceneState => $composableBuilder(
      column: $table.sceneState, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get relationshipData => $composableBuilder(
      column: $table.relationshipData,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get narrativePhase => $composableBuilder(
      column: $table.narrativePhase,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get highlights => $composableBuilder(
      column: $table.highlights, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnOrderings(column));
}

class $$ConversationsTableAnnotationComposer
    extends Composer<_$AppDatabase, $ConversationsTable> {
  $$ConversationsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<int> get characterId => $composableBuilder(
      column: $table.characterId, builder: (column) => column);

  GeneratedColumn<String> get sceneState => $composableBuilder(
      column: $table.sceneState, builder: (column) => column);

  GeneratedColumn<String> get relationshipData => $composableBuilder(
      column: $table.relationshipData, builder: (column) => column);

  GeneratedColumn<String> get narrativePhase => $composableBuilder(
      column: $table.narrativePhase, builder: (column) => column);

  GeneratedColumn<String> get highlights => $composableBuilder(
      column: $table.highlights, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$ConversationsTableTableManager extends RootTableManager<
    _$AppDatabase,
    $ConversationsTable,
    Conversation,
    $$ConversationsTableFilterComposer,
    $$ConversationsTableOrderingComposer,
    $$ConversationsTableAnnotationComposer,
    $$ConversationsTableCreateCompanionBuilder,
    $$ConversationsTableUpdateCompanionBuilder,
    (
      Conversation,
      BaseReferences<_$AppDatabase, $ConversationsTable, Conversation>
    ),
    Conversation,
    PrefetchHooks Function()> {
  $$ConversationsTableTableManager(_$AppDatabase db, $ConversationsTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ConversationsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ConversationsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ConversationsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<String> title = const Value.absent(),
            Value<int> characterId = const Value.absent(),
            Value<String> sceneState = const Value.absent(),
            Value<String> relationshipData = const Value.absent(),
            Value<String> narrativePhase = const Value.absent(),
            Value<String?> highlights = const Value.absent(),
            Value<DateTime> createdAt = const Value.absent(),
          }) =>
              ConversationsCompanion(
            id: id,
            title: title,
            characterId: characterId,
            sceneState: sceneState,
            relationshipData: relationshipData,
            narrativePhase: narrativePhase,
            highlights: highlights,
            createdAt: createdAt,
          ),
          createCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<String> title = const Value.absent(),
            required int characterId,
            Value<String> sceneState = const Value.absent(),
            Value<String> relationshipData = const Value.absent(),
            Value<String> narrativePhase = const Value.absent(),
            Value<String?> highlights = const Value.absent(),
            Value<DateTime> createdAt = const Value.absent(),
          }) =>
              ConversationsCompanion.insert(
            id: id,
            title: title,
            characterId: characterId,
            sceneState: sceneState,
            relationshipData: relationshipData,
            narrativePhase: narrativePhase,
            highlights: highlights,
            createdAt: createdAt,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$ConversationsTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $ConversationsTable,
    Conversation,
    $$ConversationsTableFilterComposer,
    $$ConversationsTableOrderingComposer,
    $$ConversationsTableAnnotationComposer,
    $$ConversationsTableCreateCompanionBuilder,
    $$ConversationsTableUpdateCompanionBuilder,
    (
      Conversation,
      BaseReferences<_$AppDatabase, $ConversationsTable, Conversation>
    ),
    Conversation,
    PrefetchHooks Function()>;
typedef $$CharactersTableCreateCompanionBuilder = CharactersCompanion Function({
  Value<int> id,
  required String name,
  Value<String?> avatar,
  required String personality,
  Value<String?> expressionMap,
});
typedef $$CharactersTableUpdateCompanionBuilder = CharactersCompanion Function({
  Value<int> id,
  Value<String> name,
  Value<String?> avatar,
  Value<String> personality,
  Value<String?> expressionMap,
});

class $$CharactersTableFilterComposer
    extends Composer<_$AppDatabase, $CharactersTable> {
  $$CharactersTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get name => $composableBuilder(
      column: $table.name, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get avatar => $composableBuilder(
      column: $table.avatar, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get personality => $composableBuilder(
      column: $table.personality, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get expressionMap => $composableBuilder(
      column: $table.expressionMap, builder: (column) => ColumnFilters(column));
}

class $$CharactersTableOrderingComposer
    extends Composer<_$AppDatabase, $CharactersTable> {
  $$CharactersTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get name => $composableBuilder(
      column: $table.name, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get avatar => $composableBuilder(
      column: $table.avatar, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get personality => $composableBuilder(
      column: $table.personality, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get expressionMap => $composableBuilder(
      column: $table.expressionMap,
      builder: (column) => ColumnOrderings(column));
}

class $$CharactersTableAnnotationComposer
    extends Composer<_$AppDatabase, $CharactersTable> {
  $$CharactersTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get avatar =>
      $composableBuilder(column: $table.avatar, builder: (column) => column);

  GeneratedColumn<String> get personality => $composableBuilder(
      column: $table.personality, builder: (column) => column);

  GeneratedColumn<String> get expressionMap => $composableBuilder(
      column: $table.expressionMap, builder: (column) => column);
}

class $$CharactersTableTableManager extends RootTableManager<
    _$AppDatabase,
    $CharactersTable,
    Character,
    $$CharactersTableFilterComposer,
    $$CharactersTableOrderingComposer,
    $$CharactersTableAnnotationComposer,
    $$CharactersTableCreateCompanionBuilder,
    $$CharactersTableUpdateCompanionBuilder,
    (Character, BaseReferences<_$AppDatabase, $CharactersTable, Character>),
    Character,
    PrefetchHooks Function()> {
  $$CharactersTableTableManager(_$AppDatabase db, $CharactersTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CharactersTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CharactersTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CharactersTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<String> name = const Value.absent(),
            Value<String?> avatar = const Value.absent(),
            Value<String> personality = const Value.absent(),
            Value<String?> expressionMap = const Value.absent(),
          }) =>
              CharactersCompanion(
            id: id,
            name: name,
            avatar: avatar,
            personality: personality,
            expressionMap: expressionMap,
          ),
          createCompanionCallback: ({
            Value<int> id = const Value.absent(),
            required String name,
            Value<String?> avatar = const Value.absent(),
            required String personality,
            Value<String?> expressionMap = const Value.absent(),
          }) =>
              CharactersCompanion.insert(
            id: id,
            name: name,
            avatar: avatar,
            personality: personality,
            expressionMap: expressionMap,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$CharactersTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $CharactersTable,
    Character,
    $$CharactersTableFilterComposer,
    $$CharactersTableOrderingComposer,
    $$CharactersTableAnnotationComposer,
    $$CharactersTableCreateCompanionBuilder,
    $$CharactersTableUpdateCompanionBuilder,
    (Character, BaseReferences<_$AppDatabase, $CharactersTable, Character>),
    Character,
    PrefetchHooks Function()>;
typedef $$MessagesTableCreateCompanionBuilder = MessagesCompanion Function({
  Value<int> id,
  required int conversationId,
  required String role,
  required String content,
  Value<DateTime> createdAt,
});
typedef $$MessagesTableUpdateCompanionBuilder = MessagesCompanion Function({
  Value<int> id,
  Value<int> conversationId,
  Value<String> role,
  Value<String> content,
  Value<DateTime> createdAt,
});

class $$MessagesTableFilterComposer
    extends Composer<_$AppDatabase, $MessagesTable> {
  $$MessagesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get conversationId => $composableBuilder(
      column: $table.conversationId,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get role => $composableBuilder(
      column: $table.role, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get content => $composableBuilder(
      column: $table.content, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnFilters(column));
}

class $$MessagesTableOrderingComposer
    extends Composer<_$AppDatabase, $MessagesTable> {
  $$MessagesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get conversationId => $composableBuilder(
      column: $table.conversationId,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get role => $composableBuilder(
      column: $table.role, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get content => $composableBuilder(
      column: $table.content, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnOrderings(column));
}

class $$MessagesTableAnnotationComposer
    extends Composer<_$AppDatabase, $MessagesTable> {
  $$MessagesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get conversationId => $composableBuilder(
      column: $table.conversationId, builder: (column) => column);

  GeneratedColumn<String> get role =>
      $composableBuilder(column: $table.role, builder: (column) => column);

  GeneratedColumn<String> get content =>
      $composableBuilder(column: $table.content, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$MessagesTableTableManager extends RootTableManager<
    _$AppDatabase,
    $MessagesTable,
    Message,
    $$MessagesTableFilterComposer,
    $$MessagesTableOrderingComposer,
    $$MessagesTableAnnotationComposer,
    $$MessagesTableCreateCompanionBuilder,
    $$MessagesTableUpdateCompanionBuilder,
    (Message, BaseReferences<_$AppDatabase, $MessagesTable, Message>),
    Message,
    PrefetchHooks Function()> {
  $$MessagesTableTableManager(_$AppDatabase db, $MessagesTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MessagesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MessagesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MessagesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<int> conversationId = const Value.absent(),
            Value<String> role = const Value.absent(),
            Value<String> content = const Value.absent(),
            Value<DateTime> createdAt = const Value.absent(),
          }) =>
              MessagesCompanion(
            id: id,
            conversationId: conversationId,
            role: role,
            content: content,
            createdAt: createdAt,
          ),
          createCompanionCallback: ({
            Value<int> id = const Value.absent(),
            required int conversationId,
            required String role,
            required String content,
            Value<DateTime> createdAt = const Value.absent(),
          }) =>
              MessagesCompanion.insert(
            id: id,
            conversationId: conversationId,
            role: role,
            content: content,
            createdAt: createdAt,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$MessagesTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $MessagesTable,
    Message,
    $$MessagesTableFilterComposer,
    $$MessagesTableOrderingComposer,
    $$MessagesTableAnnotationComposer,
    $$MessagesTableCreateCompanionBuilder,
    $$MessagesTableUpdateCompanionBuilder,
    (Message, BaseReferences<_$AppDatabase, $MessagesTable, Message>),
    Message,
    PrefetchHooks Function()>;
typedef $$WorldEntriesTableCreateCompanionBuilder = WorldEntriesCompanion
    Function({
  Value<int> id,
  required int characterId,
  required String key,
  required String content,
  Value<String> triggerMode,
  Value<String?> condition,
  Value<bool> active,
});
typedef $$WorldEntriesTableUpdateCompanionBuilder = WorldEntriesCompanion
    Function({
  Value<int> id,
  Value<int> characterId,
  Value<String> key,
  Value<String> content,
  Value<String> triggerMode,
  Value<String?> condition,
  Value<bool> active,
});

class $$WorldEntriesTableFilterComposer
    extends Composer<_$AppDatabase, $WorldEntriesTable> {
  $$WorldEntriesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get characterId => $composableBuilder(
      column: $table.characterId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get key => $composableBuilder(
      column: $table.key, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get content => $composableBuilder(
      column: $table.content, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get triggerMode => $composableBuilder(
      column: $table.triggerMode, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get condition => $composableBuilder(
      column: $table.condition, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get active => $composableBuilder(
      column: $table.active, builder: (column) => ColumnFilters(column));
}

class $$WorldEntriesTableOrderingComposer
    extends Composer<_$AppDatabase, $WorldEntriesTable> {
  $$WorldEntriesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get characterId => $composableBuilder(
      column: $table.characterId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get key => $composableBuilder(
      column: $table.key, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get content => $composableBuilder(
      column: $table.content, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get triggerMode => $composableBuilder(
      column: $table.triggerMode, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get condition => $composableBuilder(
      column: $table.condition, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get active => $composableBuilder(
      column: $table.active, builder: (column) => ColumnOrderings(column));
}

class $$WorldEntriesTableAnnotationComposer
    extends Composer<_$AppDatabase, $WorldEntriesTable> {
  $$WorldEntriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get characterId => $composableBuilder(
      column: $table.characterId, builder: (column) => column);

  GeneratedColumn<String> get key =>
      $composableBuilder(column: $table.key, builder: (column) => column);

  GeneratedColumn<String> get content =>
      $composableBuilder(column: $table.content, builder: (column) => column);

  GeneratedColumn<String> get triggerMode => $composableBuilder(
      column: $table.triggerMode, builder: (column) => column);

  GeneratedColumn<String> get condition =>
      $composableBuilder(column: $table.condition, builder: (column) => column);

  GeneratedColumn<bool> get active =>
      $composableBuilder(column: $table.active, builder: (column) => column);
}

class $$WorldEntriesTableTableManager extends RootTableManager<
    _$AppDatabase,
    $WorldEntriesTable,
    WorldEntry,
    $$WorldEntriesTableFilterComposer,
    $$WorldEntriesTableOrderingComposer,
    $$WorldEntriesTableAnnotationComposer,
    $$WorldEntriesTableCreateCompanionBuilder,
    $$WorldEntriesTableUpdateCompanionBuilder,
    (WorldEntry, BaseReferences<_$AppDatabase, $WorldEntriesTable, WorldEntry>),
    WorldEntry,
    PrefetchHooks Function()> {
  $$WorldEntriesTableTableManager(_$AppDatabase db, $WorldEntriesTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$WorldEntriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$WorldEntriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$WorldEntriesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<int> characterId = const Value.absent(),
            Value<String> key = const Value.absent(),
            Value<String> content = const Value.absent(),
            Value<String> triggerMode = const Value.absent(),
            Value<String?> condition = const Value.absent(),
            Value<bool> active = const Value.absent(),
          }) =>
              WorldEntriesCompanion(
            id: id,
            characterId: characterId,
            key: key,
            content: content,
            triggerMode: triggerMode,
            condition: condition,
            active: active,
          ),
          createCompanionCallback: ({
            Value<int> id = const Value.absent(),
            required int characterId,
            required String key,
            required String content,
            Value<String> triggerMode = const Value.absent(),
            Value<String?> condition = const Value.absent(),
            Value<bool> active = const Value.absent(),
          }) =>
              WorldEntriesCompanion.insert(
            id: id,
            characterId: characterId,
            key: key,
            content: content,
            triggerMode: triggerMode,
            condition: condition,
            active: active,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$WorldEntriesTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $WorldEntriesTable,
    WorldEntry,
    $$WorldEntriesTableFilterComposer,
    $$WorldEntriesTableOrderingComposer,
    $$WorldEntriesTableAnnotationComposer,
    $$WorldEntriesTableCreateCompanionBuilder,
    $$WorldEntriesTableUpdateCompanionBuilder,
    (WorldEntry, BaseReferences<_$AppDatabase, $WorldEntriesTable, WorldEntry>),
    WorldEntry,
    PrefetchHooks Function()>;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$ConversationsTableTableManager get conversations =>
      $$ConversationsTableTableManager(_db, _db.conversations);
  $$CharactersTableTableManager get characters =>
      $$CharactersTableTableManager(_db, _db.characters);
  $$MessagesTableTableManager get messages =>
      $$MessagesTableTableManager(_db, _db.messages);
  $$WorldEntriesTableTableManager get worldEntries =>
      $$WorldEntriesTableTableManager(_db, _db.worldEntries);
}
