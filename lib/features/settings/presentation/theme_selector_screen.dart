import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:huaben/core/theme/app_theme.dart';

class ThemeSelectorScreen extends ConsumerWidget {
  const ThemeSelectorScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentTheme = ref.watch(themeProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('选择风格'),
        backgroundColor: theme.colorScheme.surface.withValues(alpha: 0.9),
      ),
      body: GridView.builder(
        padding: const EdgeInsets.all(16),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 0.9,
        ),
        itemCount: allThemes.length,
        itemBuilder: (context, index) {
          final t = allThemes[index];
          final isSelected = currentTheme.config.name == t.name;
          return _buildThemeCard(context, ref, t, isSelected);
        },
      ),
    );
  }

  Widget _buildThemeCard(
      BuildContext context, WidgetRef ref, AppThemeConfig t, bool isSelected) {
    final isDark = t.brightness == Brightness.dark;

    return GestureDetector(
      onTap: () => ref.read(themeProvider.notifier).setTheme(t),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          color: isDark ? const Color(0xFF1a1a2e) : t.seedColor.withValues(alpha: 0.08),
          border: Border.all(
            color: isSelected ? t.seedColor : Colors.transparent,
            width: isSelected ? 2.5 : 0,
          ),
          boxShadow: isSelected
              ? [BoxShadow(color: t.seedColor.withValues(alpha: 0.3), blurRadius: 8, spreadRadius: 1)]
              : null,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isDark
                    ? const Color(0xFF2a2a3e)
                    : t.seedColor.withValues(alpha: 0.15),
              ),
              child: Center(
                child: Text(t.emoji, style: const TextStyle(fontSize: 22)),
              ),
            ),
            const SizedBox(height: 10),
            Text(t.label,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  color: isDark ? Colors.white70 : null,
                )),
            if (isSelected)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Icon(Icons.check_circle,
                    size: 16, color: t.seedColor),
              ),
          ],
        ),
      ),
    );
  }
}
