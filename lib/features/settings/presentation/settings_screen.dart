/// 设置聚合界面
///
/// 作为应用设置的入口页面，集中展示所有可配置项：
/// - API 连接配置（Endpoint / Key / 模型）
/// - 外观主题切换
/// - 运行日志查看
/// - 应用版本信息
///
/// 设计决策：
/// - 使用 ConsumerWidget 以响应式监听主题状态变化
/// - 各子项导航到独立的详情页面，而非全部内联
/// - 使用分组卡片式布局（_buildSection）提供清晰的视觉分区

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:huaben/features/settings/presentation/api_settings_screen.dart';
import 'package:huaben/features/settings/presentation/log_viewer_screen.dart';
import 'package:huaben/core/theme/app_theme.dart';

/// 设置主界面 Widget
///
/// 聚合展示四个配置分区：API 配置、外观风格、调试工具、关于信息。
/// 通过 Navigator.push 导航到各子页面。
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    // 监听主题状态以实时高亮当前选中主题
    final themeState = ref.watch(themeProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('设置'),
        backgroundColor: theme.colorScheme.surface.withValues(alpha: 0.9),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // --- API 配置分区 ---
          _buildSection(theme, 'API 配置', [
            ListTile(
              leading: const Icon(Icons.cloud_outlined),
              title: const Text('API 连接'),
              subtitle: const Text('Endpoint / Key / 模型'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const ApiSettingsScreen()),
              ),
            ),
          ]),
          const SizedBox(height: 12),
          // --- 外观风格分区 ---
          _buildSection(theme, '外观风格', [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                // 遍历所有可用主题配置
                children: allThemes.map((t) {
                  final isSelected = themeState.config.name == t.name;
                  return GestureDetector(
                    onTap: () =>
                        ref.read(themeProvider.notifier).setTheme(t),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(20),
                        // 选中主题使用其种子色作为高亮底色
                        color: isSelected
                            ? t.seedColor.withValues(alpha: 0.15)
                            : theme.colorScheme.surfaceContainerHighest
                                .withValues(alpha: 0.5),
                        border: Border.all(
                          color: isSelected ? t.seedColor : Colors.transparent,
                          width: isSelected ? 2 : 0,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(t.emoji, style: const TextStyle(fontSize: 16)),
                          const SizedBox(width: 4),
                          Text(t.label, style: const TextStyle(fontSize: 13)),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ]),
          const SizedBox(height: 12),
          // --- 调试分区 ---
          _buildSection(theme, '调试', [
            ListTile(
              leading: const Icon(Icons.article_outlined),
              title: const Text('运行日志'),
              subtitle: const Text('API 请求/响应记录'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const LogViewerScreen()),
              ),
            ),
          ]),
          const SizedBox(height: 12),
          // --- 关于分区 ---
          _buildSection(theme, '关于', [
            const ListTile(
              leading: Icon(Icons.info_outline),
              title: Text('话本'),
              subtitle: Text('v0.2.0 · AI叙事引擎'),
            ),
          ]),
        ],
      ),
    );
  }

  /// 构建设置项分组卡片
  ///
  /// [title] 分组标题，显示在卡片左上角
  /// [children] 分组内的子 Widget 列表（通常为 ListTile）
  ///
  /// 返回一个带圆角背景和固定内边距的 Container 包裹的分组。
  Widget _buildSection(ThemeData theme, String title, List<Widget> children) {
    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
            child: Text(title,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: theme.colorScheme.primary,
                )),
          ),
          ...children,
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}
