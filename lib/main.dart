/// 应用程序入口文件（main.dart）
/// 负责初始化数据库、仓库层，处理免责声明流程，并启动 Flutter 应用。
/// 使用 Riverpod 进行依赖注入，将 ChatRepository 和 CharacterRepository
/// 通过 ProviderScope 的 overrides 注入到整个 Widget 树中。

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

/// 应用程序主入口函数
/// 使用 async 以便进行数据库初始化等异步操作。
void main() async {
  // 确保 Flutter 框架绑定已初始化，以便在 runApp 之前进行异步操作
  WidgetsFlutterBinding.ensureInitialized();

  // 获取应用文档目录作为数据库存储路径
  final dbDir = await getApplicationDocumentsDirectory();
  // 拼接数据库文件完整路径
  final dbPath = p.join(dbDir.path, 'huaben.db');
  // 使用 NativeDatabase（SQLite）创建数据库实例，传入文件对象
  final db = AppDatabase(NativeDatabase(File(dbPath)));

  // 创建仓库实例，传入同一个数据库连接
  final chatRepo = ChatRepository(db);
  final charRepo = CharacterRepository(db);

  // 检查用户是否已同意免责声明
  final hasAgreed = await DisclaimerScreen.hasAgreed();

  // 启动 Flutter 应用，使用 ProviderScope 包裹以提供 Riverpod 状态管理
  runApp(
    ProviderScope(
      // 使用 overrides 将手动创建的仓库实例注入到 Provider 图中
      overrides: [
        chatRepositoryProvider.overrideWithValue(chatRepo),
        characterRepositoryProvider.overrideWithValue(charRepo),
      ],
      child: MaterialApp(
        title: '话本',
        // 关闭调试模式横幅
        debugShowCheckedModeBanner: false,
        // 设置默认主题，以蓝色为主色调，启用 Material 3 设计
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF12B7F5)),
          useMaterial3: true,
        ),
        // 根据是否已同意免责声明显示不同页面
        // 如果已同意，直接进入主应用；否则显示免责声明页面
        home: hasAgreed
            ? const HuabenApp()
            : DisclaimerScreen(onAgree: () {
                // 用户同意免责声明后，重新运行应用以进入主界面
                // 注意：这里是一个简化的处理方式，实际效果等同于 Navigate 到 HuabenApp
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
