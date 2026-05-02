import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:drift/native.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import 'core/database/database.dart';
import 'features/chat/data/chat_repository.dart';
import 'features/chat/riverpod/chat_provider.dart';
import 'features/characters/data/character_repository.dart';
import 'features/characters/riverpod/character_provider.dart';
import 'features/settings/presentation/disclaimer_screen.dart';
import 'app.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final dbDir = await getApplicationDocumentsDirectory();
  final dbPath = p.join(dbDir.path, 'huaben.db');
  final db = AppDatabase(NativeDatabase(File(dbPath)));

  final chatRepo = ChatRepository(db);
  final charRepo = CharacterRepository(db);

  final hasAgreed = await DisclaimerScreen.hasAgreed();

  runApp(
    ProviderScope(
      overrides: [
        chatRepositoryProvider.overrideWithValue(chatRepo),
        characterRepositoryProvider.overrideWithValue(charRepo),
      ],
      child: MaterialApp(
        title: '话本',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF12B7F5)),
          useMaterial3: true,
        ),
        home: hasAgreed
            ? const HuabenApp()
            : DisclaimerScreen(onAgree: () {
                runApp(
                  ProviderScope(
                    overrides: [
                      chatRepositoryProvider.overrideWithValue(chatRepo),
                      characterRepositoryProvider.overrideWithValue(charRepo),
                    ],
                    child: const HuabenApp(),
                  ),
                );
              }),
      ),
    ),
  );
}
