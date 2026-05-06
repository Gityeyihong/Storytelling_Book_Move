/// 主题系统文件（app_theme.dart）
/// 定义应用的完整主题管理系统，包括主题配置数据模型、预设主题列表、
/// 主题状态管理（ThemeState）和主题通知器（ThemeNotifier）。
/// 使用 Riverpod 的 StateNotifier 模式管理主题状态，支持浅色/深色/跟随系统三种模式。
/// 主题通过种子色（seedColor）生成 Material 3 色彩方案。

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 主题配置数据类
/// 描述一个完整主题方案，包含名称、标签、Emoji 图标、种子色和亮度偏好。
class AppThemeConfig {
  /// 主题唯一标识名，用于存储和查找
  final String name;
  /// 主题显示标签
  final String label;
  /// 主题对应的 Emoji 图标
  final String emoji;
  /// 种子色，用于生成 Material 3 色彩方案
  final Color seedColor;
  /// 亮度偏好：null 表示跟随系统，Brightness.dark 强制深色，Brightness.light 强制浅色
  final Brightness? brightness;

  const AppThemeConfig({
    required this.name,
    required this.label,
    required this.emoji,
    required this.seedColor,
    this.brightness,
  });
}

/// 内置主题预设列表（私有常量）
/// 包含 10 种预设主题，涵盖常见配色方案。
const _themes = [
  AppThemeConfig(name: 'qq_blue', label: 'QQ蓝', emoji: '🐧', seedColor: Color(0xFF12B7F5)),
  AppThemeConfig(name: 'wechat_green', label: '微信绿', emoji: '💚', seedColor: Color(0xFF07C160)),
  AppThemeConfig(name: 'sakura_pink', label: '樱花粉', emoji: '🌸', seedColor: Color(0xFFFF6B81)),
  AppThemeConfig(name: 'midnight_purple', label: '暗夜紫', emoji: '🌙', seedColor: Color(0xFF7C3AED)),
  AppThemeConfig(name: 'sunset_orange', label: '暖阳橙', emoji: '🌅', seedColor: Color(0xFFF59E0B)),
  AppThemeConfig(name: 'forest_green', label: '森林绿', emoji: '🌲', seedColor: Color(0xFF059669)),
  AppThemeConfig(name: 'ocean_teal', label: '海洋青', emoji: '🌊', seedColor: Color(0xFF0D9488)),
  AppThemeConfig(name: 'rose_gold', label: '玫瑰金', emoji: '🌹', seedColor: Color(0xFFE11D48)),
  // 纯黑主题：强制深色模式
  AppThemeConfig(name: 'dark_mode', label: '纯黑', emoji: '🖤', seedColor: Color(0xFF424242), brightness: Brightness.dark),
  // 纯白主题：强制浅色模式
  AppThemeConfig(name: 'light_mode', label: '纯白', emoji: '☁️', seedColor: Color(0xFF9E9E9E), brightness: Brightness.light),
];

/// 获取所有主题配置列表的 getter
List<AppThemeConfig> get allThemes => _themes;

/// 获取默认主题（列表第一个，QQ蓝）
AppThemeConfig defaultTheme() => _themes.first;

/// 根据主题名称查找对应的主题配置
/// [name] 主题唯一标识名
/// 返回匹配的 AppThemeConfig，找不到则返回第一个主题
AppThemeConfig getThemeByName(String name) {
  return _themes.firstWhere((t) => t.name == name, orElse: () => _themes.first);
}

/// 主题状态类
/// 封装当前的主题配置和主题模式，由 ThemeNotifier 管理。
class ThemeState {
  /// 当前使用的主题配置
  final AppThemeConfig config;
  /// 主题模式：跟随系统、浅色或深色
  final ThemeMode themeMode;

  const ThemeState({required this.config, this.themeMode = ThemeMode.system});
}

/// 主题通知器
/// 继承自 StateNotifier，管理 ThemeState 的读写和持久化。
/// 通过 SharedPreferences 持久化用户选择，启动时自动加载。
class ThemeNotifier extends StateNotifier<ThemeState> {
  // SharedPreferences 存储键
  static const _key = 'app_theme';

  /// 构造函数：初始化为默认主题，然后异步加载用户保存的偏好
  ThemeNotifier() : super(ThemeState(config: defaultTheme())) {
    _load();
  }

  /// 从 SharedPreferences 加载已保存的主题偏好
  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final name = prefs.getString(_key);
    if (name != null) {
      final config = getThemeByName(name);
      state = ThemeState(
        config: config,
        // 如果主题配置指定了固定亮度，使用对应的 ThemeMode；否则跟随系统
        themeMode: config.brightness != null
            ? (config.brightness == Brightness.dark
                ? ThemeMode.dark
                : ThemeMode.light)
            : ThemeMode.system,
      );
    }
  }

  /// 设置新主题并持久化
  /// [config] 要应用的主题配置
  Future<void> setTheme(AppThemeConfig config) async {
    final prefs = await SharedPreferences.getInstance();
    // 持久化主题名称
    await prefs.setString(_key, config.name);
    state = ThemeState(
      config: config,
      themeMode: config.brightness != null
          ? (config.brightness == Brightness.dark
              ? ThemeMode.dark
              : ThemeMode.light)
          : ThemeMode.system,
    );
  }

  /// 根据亮度构建 ThemeData
  /// [brightness] 目标亮度（浅色或深色）
  /// 返回完整的 ThemeData 实例，包含 Material 3 色彩方案和组件主题。
  ThemeData buildTheme(Brightness brightness) {
    return ThemeData(
      // 使用 ColorScheme.fromSeed 从种子色自动生成完整的色彩方案
      colorScheme: ColorScheme.fromSeed(
        seedColor: state.config.seedColor,
        brightness: brightness,
      ),
      // 启用 Material 3 设计语言
      useMaterial3: true,
      // AppBar 主题：标题居中，无阴影
      appBarTheme: const AppBarTheme(centerTitle: true, elevation: 0),
      // Card 主题：无阴影，圆角 14px
      cardTheme: CardThemeData(
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }
}

/// 全局主题 Provider
/// 使用 StateNotifierProvider 暴露 ThemeNotifier 和 ThemeState
/// 供整个应用通过 ref.watch(themeProvider) 读取
final themeProvider =
    StateNotifierProvider<ThemeNotifier, ThemeState>((ref) => ThemeNotifier());
