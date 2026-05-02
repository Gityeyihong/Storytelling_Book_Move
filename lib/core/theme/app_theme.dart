import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppThemeConfig {
  final String name;
  final String label;
  final String emoji;
  final Color seedColor;
  final Brightness? brightness;

  const AppThemeConfig({
    required this.name,
    required this.label,
    required this.emoji,
    required this.seedColor,
    this.brightness,
  });
}

const _themes = [
  AppThemeConfig(name: 'qq_blue', label: 'QQ蓝', emoji: '🐧', seedColor: Color(0xFF12B7F5)),
  AppThemeConfig(name: 'wechat_green', label: '微信绿', emoji: '💚', seedColor: Color(0xFF07C160)),
  AppThemeConfig(name: 'sakura_pink', label: '樱花粉', emoji: '🌸', seedColor: Color(0xFFFF6B81)),
  AppThemeConfig(name: 'midnight_purple', label: '暗夜紫', emoji: '🌙', seedColor: Color(0xFF7C3AED)),
  AppThemeConfig(name: 'sunset_orange', label: '暖阳橙', emoji: '🌅', seedColor: Color(0xFFF59E0B)),
  AppThemeConfig(name: 'forest_green', label: '森林绿', emoji: '🌲', seedColor: Color(0xFF059669)),
  AppThemeConfig(name: 'ocean_teal', label: '海洋青', emoji: '🌊', seedColor: Color(0xFF0D9488)),
  AppThemeConfig(name: 'rose_gold', label: '玫瑰金', emoji: '🌹', seedColor: Color(0xFFE11D48)),
  AppThemeConfig(name: 'dark_mode', label: '纯黑', emoji: '🖤', seedColor: Color(0xFF424242), brightness: Brightness.dark),
  AppThemeConfig(name: 'light_mode', label: '纯白', emoji: '☁️', seedColor: Color(0xFF9E9E9E), brightness: Brightness.light),
];

List<AppThemeConfig> get allThemes => _themes;

AppThemeConfig defaultTheme() => _themes.first;

AppThemeConfig getThemeByName(String name) {
  return _themes.firstWhere((t) => t.name == name, orElse: () => _themes.first);
}

class ThemeState {
  final AppThemeConfig config;
  final ThemeMode themeMode;

  const ThemeState({required this.config, this.themeMode = ThemeMode.system});
}

class ThemeNotifier extends StateNotifier<ThemeState> {
  static const _key = 'app_theme';

  ThemeNotifier() : super(ThemeState(config: defaultTheme())) {
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final name = prefs.getString(_key);
    if (name != null) {
      final config = getThemeByName(name);
      state = ThemeState(
        config: config,
        themeMode: config.brightness != null
            ? (config.brightness == Brightness.dark
                ? ThemeMode.dark
                : ThemeMode.light)
            : ThemeMode.system,
      );
    }
  }

  Future<void> setTheme(AppThemeConfig config) async {
    final prefs = await SharedPreferences.getInstance();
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

  ThemeData buildTheme(Brightness brightness) {
    return ThemeData(
      colorScheme: ColorScheme.fromSeed(
        seedColor: state.config.seedColor,
        brightness: brightness,
      ),
      useMaterial3: true,
      appBarTheme: const AppBarTheme(centerTitle: true, elevation: 0),
      cardTheme: CardThemeData(
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }
}

final themeProvider =
    StateNotifierProvider<ThemeNotifier, ThemeState>((ref) => ThemeNotifier());
