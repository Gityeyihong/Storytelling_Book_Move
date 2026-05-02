import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:huaben/core/expression_map.dart';
import 'package:huaben/core/utils.dart';
import 'package:huaben/core/prompt/scene_manager.dart';
import 'package:huaben/core/prompt/template_builder.dart';
import 'package:huaben/features/chat/riverpod/chat_provider.dart';

class DebugPanel extends ConsumerWidget {
  const DebugPanel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final chatState = ref.watch(chatProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('调试面板'),
        backgroundColor: theme.colorScheme.surface.withValues(alpha: 0.8),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buildSection(context, '情绪标签解析测试', [
            _buildTestItem(
              context,
              '基本解析',
              () {
                final result =
                    parseEmotionTag('[情绪: 开心]你好！');
                return '标签: ${result.tag}, 内容: ${result.content}';
              },
            ),
            _buildTestItem(
              context,
              '无标签解析',
              () {
                final result = parseEmotionTag('普通文本');
                return '标签: ${result.tag ?? "无"}, 内容: ${result.content}';
              },
            ),
          ]),
          _buildSection(context, 'Emoji 映射测试', [
            _buildTestItem(
              context,
              '默认映射',
              () {
                final em = ExpressionMap();
                final buffer = StringBuffer();
                for (final emotion in em.supportedEmotions.take(10)) {
                  buffer.writeln('$emotion → ${em.getEmoji(emotion)}');
                }
                return buffer.toString().trim();
              },
            ),
          ]),
          _buildSection(context, '场景解析测试', [
            _buildTestItem(
              context,
              '地点检测',
              () {
                final scene = SceneManager();
                final locations = scene.detectLocations('穿过森林来到酒馆。');
                return locations.join(', ');
              },
            ),
            _buildTestItem(
              context,
              '天气检测',
              () {
                final scene = SceneManager();
                final weather = scene.detectWeather('外面下着倾盆大雨。');
                return weather ?? '未检测到';
              },
            ),
            _buildTestItem(
              context,
              '时间检测',
              () {
                final scene = SceneManager();
                final time = scene.detectTimeOfDay('夜幕降临');
                return time ?? '未检测到';
              },
            ),
          ]),
          _buildSection(context, '提示词生成预览', [
            _buildTestItem(
              context,
              '完整提示词',
              () {
                final builder = TemplateBuilder();
                return builder.buildPrompt(
                  characterPersonality: '温柔善良的少女，喜欢花朵和小动物。',
                  sceneDescription:
                      '[当前场景] 地点：花园 | 时间：下午 | 天气：晴朗',
                  relationshipDescription: '你们互相有好感。',
                  highlights: '你们刚刚一起种下了一棵樱花树。',
                  worldEntries: ['花园中有一只神秘的白色猫咪。'],
                  narrativeGuidance: '展开剧情，增加互动。',
                  userMessage: '这朵花真漂亮。',
                );
              },
              maxLines: 30,
            ),
          ]),
          _buildSection(context, '聊天状态', [
            _buildInfoTile('消息数量', '${chatState.messages.length}'),
            _buildInfoTile('加载中', '${chatState.isLoading}'),
            if (chatState.messages.isNotEmpty)
              _buildInfoTile(
                '最后消息',
                chatState.messages.last.content.length > 30
                    ? '${chatState.messages.last.content.substring(0, 30)}...'
                    : chatState.messages.last.content,
              ),
          ]),
          _buildSection(context, '环境信息', [
            _buildInfoTile('平台', Theme.of(context).platform.toString()),
            _buildInfoTile('主题模式', Theme.of(context).brightness.toString()),
            _buildInfoTile(
              '色彩方案',
              theme.colorScheme.primary.toString(),
            ),
          ]),
        ],
      ),
    );
  }

  Widget _buildSection(
      BuildContext context, String title, List<Widget> items) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: Theme.of(context).colorScheme.primary,
                  ),
            ),
            const SizedBox(height: 8),
            ...items,
          ],
        ),
      ),
    );
  }

  Widget _buildTestItem(
    BuildContext context,
    String label,
    String Function() test, {
    int maxLines = 5,
  }) {
    final result = test();
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: Theme.of(context).colorScheme.secondary,
                ),
          ),
          const SizedBox(height: 4),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Theme.of(context)
                  .colorScheme
                  .surfaceContainerHighest
                  .withValues(alpha: 0.5),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              result,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontFamily: 'monospace',
                  ),
              maxLines: maxLines,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoTile(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label),
          Text(
            value,
            style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
          ),
        ],
      ),
    );
  }
}
