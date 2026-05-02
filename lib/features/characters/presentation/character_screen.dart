import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:drift/drift.dart' hide Column;
import 'package:dio/dio.dart';
import 'package:huaben/core/database/database.dart';
import 'package:huaben/core/api/api_config.dart';
import 'package:huaben/features/chat/data/chat_repository.dart';
import 'package:huaben/features/chat/riverpod/chat_provider.dart';
import '../riverpod/character_provider.dart';

class CharacterScreen extends ConsumerStatefulWidget {
  const CharacterScreen({super.key});

  @override
  ConsumerState<CharacterScreen> createState() => _CharacterScreenState();
}

class _CharacterScreenState extends ConsumerState<CharacterScreen> {
  List<Character> _characters = [];
  Map<int, List<WorldEntry>> _worldBooks = {};
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final notifier = ref.read(characterProvider.notifier);
    await notifier.loadCharacters();
    final state = ref.read(characterProvider);
    setState(() => _characters = state.characters);

    final repo = ref.read(chatRepositoryProvider);
    if (repo != null) {
      final map = <int, List<WorldEntry>>{};
      for (final c in _characters) {
        map[c.id] = await repo.getWorldEntries(c.id);
      }
      setState(() {
        _worldBooks = map;
        _loading = false;
      });
    }
  }

  void _showCreateWizard() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      enableDrag: false,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _CharacterWizard(onComplete: () {
        Navigator.pop(context);
        _load();
      }),
    );
  }

  void _showEditWizard(Character char) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      enableDrag: false,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _CharacterWizard(
        existing: char,
        existingWorldEntries: _worldBooks[char.id] ?? [],
        onComplete: () {
          Navigator.pop(context);
          _load();
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(characterProvider);
    final theme = Theme.of(context);
    _characters = state.characters;

    return Scaffold(
      appBar: AppBar(
        title: const Text('角色管理'),
        backgroundColor: theme.colorScheme.surface.withValues(alpha: 0.9),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_circle),
            onPressed: _showCreateWizard,
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _characters.isEmpty
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.people_outline,
                          size: 64,
                          color: theme.colorScheme.primary
                              .withValues(alpha: 0.4)),
                      const SizedBox(height: 12),
                      const Text('还没有角色',
                          style: TextStyle(color: Colors.grey, fontSize: 16)),
                      const SizedBox(height: 4),
                      const Text('点击右上角 + 创建',
                          style: TextStyle(color: Colors.grey, fontSize: 13)),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: _characters.length,
                  itemBuilder: (context, index) {
                    final char = _characters[index];
                    final isSelected =
                        state.selectedCharacter?.id == char.id;
                    final entries = _worldBooks[char.id] ?? [];
                    return _buildCharacterCard(
                        context, char, isSelected, entries);
                  },
                ),
    );
  }

  Widget _buildCharacterCard(BuildContext context, Character char,
      bool isSelected, List<WorldEntry> worldEntries) {
    final theme = Theme.of(context);
    final notifier = ref.read(characterProvider.notifier);

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: isSelected ? theme.colorScheme.primary : Colors.transparent,
          width: isSelected ? 2 : 0,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => notifier.selectCharacter(char),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 26,
                    backgroundColor: theme.colorScheme.primaryContainer,
                    child: Text(char.avatar ?? char.name[0],
                        style: TextStyle(
                            fontSize: 20,
                            color: theme.colorScheme.onPrimaryContainer)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(char.name,
                                style: const TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w600)),
                            if (isSelected) ...[
                              const SizedBox(width: 6),
                              Icon(Icons.check_circle,
                                  size: 18,
                                  color: theme.colorScheme.primary),
                            ],
                          ],
                        ),
                        Text(char.personality,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                fontSize: 12,
                                color: theme.colorScheme.onSurface
                                    .withValues(alpha: 0.6))),
                      ],
                    ),
                  ),
                  PopupMenuButton<String>(
                    onSelected: (a) {
                      if (a == 'edit') _showEditWizard(char);
                      if (a == 'delete') _confirmDelete(char);
                    },
                    itemBuilder: (_) => [
                      const PopupMenuItem(value: 'edit', child: Text('编辑')),
                      const PopupMenuItem(
                          value: 'delete',
                          child: Text('删除',
                              style: TextStyle(color: Colors.red))),
                    ],
                  ),
                ],
              ),
              if (worldEntries.isNotEmpty) ...[
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: worldEntries.map((e) {
                    return Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.tertiaryContainer
                            .withValues(alpha: 0.5),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '📖 ${e.key}',
                        style: TextStyle(
                          fontSize: 10,
                          color: theme.colorScheme.onTertiaryContainer,
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  void _confirmDelete(Character char) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('删除角色'),
        content: Text('确定删除「${char.name}」吗？\n关联的世界书条目也会一并删除。'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('取消')),
          TextButton(
            onPressed: () async {
              await ref
                  .read(characterProvider.notifier)
                  .deleteCharacter(char.id);
              Navigator.pop(ctx);
              _load();
            },
            child: const Text('删除', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
}

// Character creation wizard with integrated world book
class _CharacterWizard extends ConsumerStatefulWidget {
  final Character? existing;
  final List<WorldEntry> existingWorldEntries;
  final VoidCallback onComplete;

  const _CharacterWizard({
    this.existing,
    this.existingWorldEntries = const [],
    required this.onComplete,
  });

  @override
  ConsumerState<_CharacterWizard> createState() => _CharacterWizardState();
}

class _CharacterWizardState extends ConsumerState<_CharacterWizard> {
  int _step = 0;
  final _nameCtrl = TextEditingController();
  final _personalityCtrl = TextEditingController();
  final _avatarCtrl = TextEditingController();
  final _exprCtrl = TextEditingController();

  // World entries
  final List<_WorldEntryData> _worldEntries = [];

  // AI generation
  bool _aiGenerating = false;
  String _genPrompt = '';

  @override
  void initState() {
    super.initState();
    if (widget.existing != null) {
      _nameCtrl.text = widget.existing!.name;
      _personalityCtrl.text = widget.existing!.personality;
      _avatarCtrl.text = widget.existing!.avatar ?? '';
      _exprCtrl.text = widget.existing!.expressionMap ?? '';
      for (final e in widget.existingWorldEntries) {
        _worldEntries.add(_WorldEntryData(
          key: e.key,
          content: e.content,
          triggerMode: e.triggerMode,
          condition: e.condition ?? '',
        ));
      }
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _personalityCtrl.dispose();
    _avatarCtrl.dispose();
    _exprCtrl.dispose();
    super.dispose();
  }

  Future<void> _aiGenerate() async {
    final prompt = _genPrompt.trim();
    if (prompt.isEmpty) return;

    setState(() => _aiGenerating = true);

    try {
      final isConfigured = await ApiConfig.isConfigured();
      if (!isConfigured) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('请先在「设置」中配置 API')),
          );
        }
        setState(() => _aiGenerating = false);
        return;
      }

      final endpoint = await ApiConfig.getEndpoint();
      final apiKey = await ApiConfig.getApiKey();
      final model = await ApiConfig.getModel();

      final dio = Dio(BaseOptions(
        connectTimeout: const Duration(seconds: 30),
        receiveTimeout: const Duration(seconds: 30),
      ));

      final response = await dio.post(
        endpoint,
        data: {
          'model': model,
          'messages': [
            {
              'role': 'user',
              'content': '''请根据以下描述生成一个角色卡，用JSON格式返回：
{
  "name": "角色名称",
  "personality": "详细的角色人格描述（50-200字）",
  "avatar": "一个Emoji",
  "world_entries": [
    {"key": "条目名", "content": "世界观内容", "trigger_mode": "keyword", "condition": "{\\"keywords\\":[\\"关键词1\\"]}"}
  ]
}

描述：$prompt

只返回JSON，不要其他内容。'''
            }
          ],
          'max_tokens': 2048,
          'temperature': 0.7,
          'stream': false,
        },
        options: Options(headers: {
          'Authorization': 'Bearer $apiKey',
          'Content-Type': 'application/json',
        }),
      );

      final data = response.data;
      final content = data['choices']?[0]?['message']?['content'] ?? '';
      // Extract JSON
      final jsonStart = content.indexOf('{');
      final jsonEnd = content.lastIndexOf('}');
      if (jsonStart >= 0 && jsonEnd > jsonStart) {
        final jsonStr = content.substring(jsonStart, jsonEnd + 1);
        final json = jsonDecode(jsonStr) as Map<String, dynamic>;
        _nameCtrl.text = json['name'] ?? '';
        _personalityCtrl.text = json['personality'] ?? '';
        _avatarCtrl.text = json['avatar'] ?? '';
        final entries = json['world_entries'] as List<dynamic>? ?? [];
        _worldEntries.clear();
        for (final e in entries) {
          _worldEntries.add(_WorldEntryData(
            key: e['key'] ?? '',
            content: e['content'] ?? '',
            triggerMode: e['trigger_mode'] ?? 'keyword',
            condition: e['condition'] ?? '',
          ));
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('生成失败: $e')),
        );
      }
    }

    setState(() => _aiGenerating = false);
  }

  Future<void> _save() async {
    if (_nameCtrl.text.trim().isEmpty || _personalityCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('名称和人格描述不能为空')),
      );
      return;
    }

    final notifier = ref.read(characterProvider.notifier);
    int charId;

    if (widget.existing != null) {
      charId = widget.existing!.id;
      await notifier.updateCharacter(widget.existing!.copyWith(
        name: _nameCtrl.text.trim(),
        personality: _personalityCtrl.text.trim(),
        avatar: Value(_avatarCtrl.text.trim().isEmpty
            ? null
            : _avatarCtrl.text.trim()),
        expressionMap: Value(_exprCtrl.text.trim().isEmpty
            ? null
            : _exprCtrl.text.trim()),
      ));
      // Delete old world entries
      final repo = ref.read(chatRepositoryProvider);
      if (repo != null) {
        final oldEntries = await repo.getWorldEntries(charId);
        for (final e in oldEntries) {
          await repo.deleteWorldEntry(e.id);
        }
      }
    } else {
      await notifier.addCharacter(
        name: _nameCtrl.text.trim(),
        personality: _personalityCtrl.text.trim(),
        avatar: _avatarCtrl.text.trim().isEmpty
            ? null
            : _avatarCtrl.text.trim(),
        expressionMap: _exprCtrl.text.trim().isEmpty
            ? null
            : _exprCtrl.text.trim(),
      );
      final state = ref.read(characterProvider);
      final newest = state.characters.isNotEmpty
          ? state.characters.last
          : null;
      charId = newest?.id ?? -1;
    }

    // Save world entries
    final repo = ref.read(chatRepositoryProvider);
    if (repo != null && charId > 0) {
      for (final e in _worldEntries) {
        if (e.key.isNotEmpty && e.content.isNotEmpty) {
          await repo.addWorldEntry(
            characterId: charId,
            key: e.key,
            content: e.content,
            triggerMode: e.triggerMode,
            condition: e.triggerMode == 'always' ? null : e.condition,
          );
        }
      }
    }

    widget.onComplete();
  }

  void _addWorldEntry() {
    setState(() => _worldEntries.add(_WorldEntryData()));
  }

  void _removeWorldEntry(int index) {
    setState(() => _worldEntries.removeAt(index));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      height: MediaQuery.of(context).size.height * 0.92,
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Column(
        children: [
          // Step indicator
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
            child: Row(
              children: [
                _stepDot(0, '基础信息'),
                const Expanded(
                    child: Divider(indent: 4, endIndent: 4)),
                _stepDot(1, 'AI生成'),
                const Expanded(
                    child: Divider(indent: 4, endIndent: 4)),
                _stepDot(2, '世界书'),
              ],
            ),
          ),
          const Divider(),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: _buildStepContent(theme),
            ),
          ),
          // Bottom buttons
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
            child: Row(
              children: [
                if (_step > 0)
                  OutlinedButton(
                    onPressed: () => setState(() => _step--),
                    child: const Text('上一步'),
                  ),
                const Spacer(),
                if (_step < 2)
                  FilledButton(
                    onPressed: () => setState(() => _step++),
                    child: const Text('下一步'),
                  )
                else
                  FilledButton(
                    onPressed: _save,
                    child: Text(widget.existing != null ? '保存' : '创建角色'),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _stepDot(int step, String label) {
    final active = _step >= step;
    final current = _step == step;
    final theme = Theme.of(context);
    return Column(
      children: [
        Container(
          width: current ? 28 : 22,
          height: current ? 28 : 22,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: active ? theme.colorScheme.primary : theme.colorScheme.surfaceContainerHighest,
            border: Border.all(
              color: active
                  ? theme.colorScheme.primary
                  : theme.colorScheme.outline.withValues(alpha: 0.3),
              width: 2,
            ),
          ),
          child: Center(
            child: active
                ? Icon(Icons.check, size: 14, color: theme.colorScheme.onPrimary)
                : Text('${step + 1}', style: const TextStyle(fontSize: 11)),
          ),
        ),
        const SizedBox(height: 4),
        Text(label, style: const TextStyle(fontSize: 10)),
      ],
    );
  }

  Widget _buildStepContent(ThemeData theme) {
    switch (_step) {
      case 0:
        return _buildBasicInfo(theme);
      case 1:
        return _buildAiGeneration(theme);
      case 2:
        return _buildWorldBook(theme);
      default:
        return const SizedBox();
    }
  }

  Widget _buildBasicInfo(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('角色基础信息',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 16),
        TextField(
          controller: _nameCtrl,
          decoration: InputDecoration(
            labelText: '角色名称 *',
            hintText: '例如：小樱',
            border:
                OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            prefixIcon: const Icon(Icons.person),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _personalityCtrl,
          maxLines: 6,
          decoration: InputDecoration(
            labelText: '人格描述 *',
            hintText: '例如：温柔善良的少女，住在樱花庄园，喜欢花朵和小动物。说话轻声细语，内心却有着坚强的信念...',
            border:
                OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            prefixIcon: const Icon(Icons.psychology),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _avatarCtrl,
          decoration: InputDecoration(
            labelText: '头像 Emoji',
            hintText: '例如：🌸 或 👧',
            border:
                OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            prefixIcon: const Icon(Icons.face),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _exprCtrl,
          decoration: InputDecoration(
            labelText: '自定义情绪映射 JSON（可选）',
            hintText: '{"开心":"🎉","悲伤":"💔"}',
            border:
                OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            prefixIcon: const Icon(Icons.emoji_emotions),
          ),
        ),
      ],
    );
  }

  Widget _buildAiGeneration(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('AI 辅助生成',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 6),
        Text('描述你想要的角色，AI 将自动生成角色卡和世界书。',
            style: TextStyle(
                fontSize: 13, color: theme.colorScheme.onSurface.withValues(alpha: 0.6))),
        const SizedBox(height: 16),
        TextField(
          maxLines: 4,
          decoration: InputDecoration(
            hintText: '例如：一个来自魔法学院的傲娇少女，擅长火系魔法，口头禅是"笨蛋"...',
            border:
                OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          ),
          onChanged: (v) => _genPrompt = v,
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          height: 44,
          child: FilledButton.icon(
            onPressed: _aiGenerating ? null : _aiGenerate,
            icon: _aiGenerating
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.auto_awesome),
            label: Text(_aiGenerating ? '生成中...' : 'AI 生成角色卡'),
          ),
        ),
        const SizedBox(height: 16),
        // Preview
        if (_nameCtrl.text.isNotEmpty) ...[
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: theme.colorScheme.primaryContainer.withValues(alpha: 0.3),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('预览',
                    style: TextStyle(
                        color: theme.colorScheme.primary,
                        fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                Row(
                  children: [
                    CircleAvatar(
                      radius: 20,
                      backgroundColor: theme.colorScheme.primaryContainer,
                      child: Text(_avatarCtrl.text.isEmpty
                          ? _nameCtrl.text.isNotEmpty
                              ? _nameCtrl.text[0]
                              : '?'
                          : _avatarCtrl.text,
                          style: TextStyle(
                              color:
                                  theme.colorScheme.onPrimaryContainer)),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(_nameCtrl.text,
                          style: const TextStyle(
                              fontWeight: FontWeight.w600)),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(_personalityCtrl.text,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12)),
                if (_worldEntries.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text('世界书：${_worldEntries.length}条',
                      style: TextStyle(
                          fontSize: 11, color: theme.colorScheme.primary)),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildWorldBook(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text('世界书条目',
                  style:
                      TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            ),
            TextButton.icon(
              onPressed: _addWorldEntry,
              icon: const Icon(Icons.add, size: 18),
              label: const Text('添加'),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text('为角色添加世界观设定，AI会根据对话内容自动触发相关条目。',
            style: TextStyle(
                fontSize: 12,
                color: theme.colorScheme.onSurface.withValues(alpha: 0.5))),
        const SizedBox(height: 12),
        if (_worldEntries.isEmpty)
          Center(
            child: Text('暂无世界书条目\n点击上方「添加」按钮创建',
                textAlign: TextAlign.center,
                style: TextStyle(
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.3))),
          )
        else
          ...List.generate(_worldEntries.length, (i) {
            final e = _worldEntries[i];
            return Card(
              margin: const EdgeInsets.only(bottom: 8),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: TextEditingController(text: e.key),
                            decoration: const InputDecoration(
                              hintText: '条目名称',
                              isDense: true,
                              border: InputBorder.none,
                            ),
                            style: const TextStyle(
                                fontWeight: FontWeight.w600),
                            onChanged: (v) => e.key = v,
                          ),
                        ),
                        _triggerChip(e),
                        IconButton(
                          icon: const Icon(Icons.close, size: 18),
                          onPressed: () => _removeWorldEntry(i),
                        ),
                      ],
                    ),
                    TextField(
                      controller:
                          TextEditingController(text: e.content),
                      maxLines: 3,
                      decoration: const InputDecoration(
                        hintText: '世界设定的详细描述...',
                        isDense: true,
                        border: InputBorder.none,
                      ),
                      style: const TextStyle(fontSize: 13),
                      onChanged: (v) => e.content = v,
                    ),
                    if (e.triggerMode != 'always')
                      TextField(
                        controller:
                            TextEditingController(text: e.condition),
                        decoration: InputDecoration(
                          hintText: e.triggerMode == 'keyword'
                              ? '关键词JSON, 如 {"keywords":["剑"]}'
                              : '场景JSON, 如 {"location":"森林"}',
                          isDense: true,
                          border: InputBorder.none,
                        ),
                        style: const TextStyle(
                            fontSize: 11, fontFamily: 'monospace'),
                        onChanged: (v) => e.condition = v,
                      ),
                  ],
                ),
              ),
            );
          }),
      ],
    );
  }

  Widget _triggerChip(_WorldEntryData e) {
    return GestureDetector(
      onTap: () {
        final modes = ['keyword', 'scene', 'always'];
        final idx = (modes.indexOf(e.triggerMode) + 1) % 3;
        setState(() => e.triggerMode = modes[idx]);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(
          color: Colors.grey.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(
          switch (e.triggerMode) {
            'keyword' => '🔑 关键词',
            'scene' => '🎬 场景',
            _ => '📌 始终',
          },
          style: const TextStyle(fontSize: 10),
        ),
      ),
    );
  }
}

class _WorldEntryData {
  String key;
  String content;
  String triggerMode;
  String condition;

  _WorldEntryData({
    this.key = '',
    this.content = '',
    this.triggerMode = 'keyword',
    this.condition = '',
  });
}
