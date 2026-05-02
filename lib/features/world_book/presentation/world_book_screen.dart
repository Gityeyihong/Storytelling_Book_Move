import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:drift/drift.dart' hide Column;
import 'package:huaben/core/database/database.dart';
import 'package:huaben/features/chat/data/chat_repository.dart';
import 'package:huaben/features/chat/riverpod/chat_provider.dart';
import 'package:huaben/features/characters/riverpod/character_provider.dart';

class WorldBookScreen extends ConsumerStatefulWidget {
  const WorldBookScreen({super.key});

  @override
  ConsumerState<WorldBookScreen> createState() => _WorldBookScreenState();
}

class _WorldBookScreenState extends ConsumerState<WorldBookScreen> {
  List<WorldEntry> _entries = [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final charState = ref.read(characterProvider);
    if (charState.selectedCharacter == null) return;
    final db = ref.read(chatRepositoryProvider)!;
    final entries = await (db as ChatRepository).getWorldEntries(
        charState.selectedCharacter!.id);
    setState(() => _entries = entries);
  }

  void _showEditor({WorldEntry? existing}) {
    final keyCtrl = TextEditingController(text: existing?.key ?? '');
    final contentCtrl = TextEditingController(text: existing?.content ?? '');
    String triggerMode = existing?.triggerMode ?? 'keyword';
    final conditionCtrl =
        TextEditingController(text: existing?.condition ?? '');
    bool active = existing?.active ?? true;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setInnerState) {
            return Padding(
              padding: EdgeInsets.fromLTRB(20, 16, 20,
                  MediaQuery.of(ctx).viewInsets.bottom + 20),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                            color: Colors.grey[300],
                            borderRadius: BorderRadius.circular(2)),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(existing != null ? '编辑世界条目' : '添加世界条目',
                        style: const TextStyle(
                            fontSize: 20, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 12),
                    TextField(
                      controller: keyCtrl,
                      decoration: InputDecoration(
                        labelText: '条目名称 *',
                        hintText: '例如: sword, forest_lore',
                        border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: contentCtrl,
                      maxLines: 4,
                      decoration: InputDecoration(
                        labelText: '条目内容 *',
                        hintText: '世界设定的详细描述...',
                        border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text('触发模式', style: Theme.of(ctx).textTheme.labelMedium),
                    const SizedBox(height: 6),
                    SegmentedButton<String>(
                      segments: const [
                        ButtonSegment(value: 'keyword', label: Text('关键词')),
                        ButtonSegment(value: 'scene', label: Text('场景')),
                        ButtonSegment(value: 'always', label: Text('始终')),
                      ],
                      selected: {triggerMode},
                      onSelectionChanged: (v) =>
                          setInnerState(() => triggerMode = v.first),
                    ),
                    if (triggerMode != 'always') ...[
                      const SizedBox(height: 10),
                      TextField(
                        controller: conditionCtrl,
                        maxLines: 3,
                        decoration: InputDecoration(
                          labelText: triggerMode == 'keyword'
                              ? '触发条件 (JSON)'
                              : '场景条件 (JSON)',
                          hintText: triggerMode == 'keyword'
                              ? '{"keywords":["剑","武器"]}'
                              : '{"location":"森林","timeOfDay":"夜晚"}',
                          border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                    ],
                    const SizedBox(height: 10),
                    SwitchListTile(
                      title: const Text('启用'),
                      value: active,
                      onChanged: (v) => setInnerState(() => active = v),
                      contentPadding: EdgeInsets.zero,
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: FilledButton(
                        onPressed: () async {
                          if (keyCtrl.text.trim().isEmpty ||
                              contentCtrl.text.trim().isEmpty) return;
                          final db = ref.read(chatRepositoryProvider)!;
                          if (existing != null) {
                            await db.updateWorldEntry(WorldEntry(
                              id: existing.id,
                              characterId: existing.characterId,
                              key: keyCtrl.text.trim(),
                              content: contentCtrl.text.trim(),
                              triggerMode: triggerMode,
                              condition: triggerMode == 'always'
                                  ? null
                                  : conditionCtrl.text.trim(),
                              active: active,
                            ));
                          } else {
                            final charState =
                                ref.read(characterProvider);
                            if (charState.selectedCharacter == null) return;
                            await db.addWorldEntry(
                              characterId:
                                  charState.selectedCharacter!.id,
                              key: keyCtrl.text.trim(),
                              content: contentCtrl.text.trim(),
                              triggerMode: triggerMode,
                              condition: triggerMode == 'always'
                                  ? null
                                  : conditionCtrl.text.trim(),
                              active: active,
                            );
                          }
                          Navigator.pop(ctx);
                          _load();
                        },
                        child: Text(existing != null ? '保存' : '添加'),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final charState = ref.watch(characterProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('世界书'),
        centerTitle: true,
        backgroundColor: theme.colorScheme.surface.withValues(alpha: 0.9),
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: charState.selectedCharacter != null
                ? () => _showEditor()
                : null,
          ),
        ],
      ),
      body: charState.selectedCharacter == null
          ? const Center(
              child: Text('请先在「角色」Tab 选择角色',
                  style: TextStyle(color: Colors.grey)))
          : _entries.isEmpty
              ? const Center(child: Text('还没有世界书条目\n点击右上角 + 添加',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.grey)))
              : ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: _entries.length,
                  itemBuilder: (context, index) {
                    final entry = _entries[index];
                    return Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                      child: ListTile(
                        title: Text(entry.key,
                            style: const TextStyle(fontWeight: FontWeight.w600)),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(entry.content, maxLines: 2,
                                overflow: TextOverflow.ellipsis),
                            Row(
                              children: [
                                Chip(
                                  label: Text(entry.triggerMode,
                                      style: const TextStyle(fontSize: 11)),
                                  materialTapTargetSize:
                                      MaterialTapTargetSize.shrinkWrap,
                                  visualDensity: VisualDensity.compact,
                                ),
                                if (!entry.active)
                                  const Chip(
                                    label: Text('禁用',
                                        style: TextStyle(fontSize: 11)),
                                    materialTapTargetSize:
                                        MaterialTapTargetSize.shrinkWrap,
                                    visualDensity: VisualDensity.compact,
                                  ),
                              ],
                            ),
                          ],
                        ),
                        trailing: PopupMenuButton<String>(
                          onSelected: (action) async {
                            if (action == 'edit') _showEditor(existing: entry);
                            if (action == 'delete') {
                              await ref
                                  .read(chatRepositoryProvider)!
                                  .deleteWorldEntry(entry.id);
                              _load();
                            }
                          },
                          itemBuilder: (_) => [
                            const PopupMenuItem(value: 'edit', child: Text('编辑')),
                            const PopupMenuItem(
                                value: 'delete',
                                child: Text('删除',
                                    style: TextStyle(color: Colors.red))),
                          ],
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}
