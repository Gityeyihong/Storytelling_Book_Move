/// 应用主界面文件（app.dart）
/// 定义 HuabenApp 根 Widget 和 MainShell 底部导航外壳。
/// HuabenApp 负责 MaterialApp 配置、主题管理和深色模式切换。
/// MainShell 提供底部导航栏，包含三个标签页：对话、角色、设置。

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/theme/app_theme.dart';
import 'features/chat/presentation/conversation_list_screen.dart';
import 'features/characters/presentation/character_screen.dart';
import 'features/settings/presentation/settings_screen.dart';

/// 应用根组件
/// 继承自 ConsumerWidget，可以读取 Riverpod 状态。
/// 负责构建 MaterialApp，包括主题、深色模式和首页路由。
class HuabenApp extends ConsumerWidget {
  const HuabenApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // 监听 ThemeNotifier，用于获取当前主题配置和构建 ThemeData
    final themeNotifier = ref.watch(themeProvider.notifier);
    // 监听 ThemeState，获取当前主题模式和配置
    final themeState = ref.watch(themeProvider);

    return MaterialApp(
      title: '话本',
      debugShowCheckedModeBanner: false,
      // 浅色主题
      theme: themeNotifier.buildTheme(Brightness.light),
      // 深色主题
      darkTheme: themeNotifier.buildTheme(Brightness.dark),
      // 主题模式：根据用户选择的主题配置决定跟随系统、浅色或深色
      themeMode: themeState.themeMode,
      // 首页为主外壳页面（包含底部导航）
      home: const MainShell(),
    );
  }
}

/// 主外壳组件
/// 使用 ConsumerStatefulWidget 以便内部维护底部导航的当前索引状态。
/// 通过 Scaffold + IndexedStack 实现页面切换，保持各标签页状态。
class MainShell extends ConsumerStatefulWidget {
  const MainShell({super.key});

  @override
  ConsumerState<MainShell> createState() => _MainShellState();
}

/// MainShell 的状态类
/// 管理底部导航栏的当前选中索引，控制 IndexedStack 显示的页面。
class _MainShellState extends ConsumerState<MainShell> {
  // 当前选中的导航项索引，默认为 0（对话页）
  int _currentIndex = 0;

  // 底部导航对应的三个页面，使用 const 提升性能
  final _pages = const <Widget>[
    ConversationListScreen(),
    CharacterScreen(),
    SettingsScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      // IndexedStack 保持所有子页面存活，仅在切换时改变可见性，避免重复重建
      body: IndexedStack(index: _currentIndex, children: _pages),
      // Material 3 风格的底部导航栏
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        // 点击导航项时更新索引，触发页面切换
        onDestinationSelected: (index) =>
            setState(() => _currentIndex = index),
        // 选中指示器颜色使用主题的主容器色
        indicatorColor: theme.colorScheme.primaryContainer,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.chat_bubble_outline),
            selectedIcon: Icon(Icons.chat_bubble),
            label: '对话',
          ),
          NavigationDestination(
            icon: Icon(Icons.people_outline),
            selectedIcon: Icon(Icons.people),
            label: '角色',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings),
            label: '设置',
          ),
        ],
      ),
    );
  }
}
