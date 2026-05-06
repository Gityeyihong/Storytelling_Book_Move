/// 角色管理主界面
///
/// 提供角色的创建、编辑、删除、选择功能，
/// 以及角色关联的世界书条目的展示和管理。
/// 包含一个三步引导式创建向导（基础信息 → AI辅助生成 → 世界书配置）。
/// 支持通过 AI API 自动生成角色卡和世界观设定。
///
/// 设计决策：
/// - 使用 ConsumerStatefulWidget 以同时访问 Riverpod 状态和本地 State
/// - 创建/编辑向导使用底部弹出面板（ModalBottomSheet）以减少页面跳转
/// - AI 生成功能为可选增强，非必需依赖

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:drift/drift.dart' hide Column; // 避免与 Flutter 的 Column widget 冲突
import 'package:dio/dio.dart';
import 'package:huaben/core/database/database.dart';
import 'package:huaben/core/api/api_config.dart';
import 'package:huaben/features/chat/data/chat_repository.dart';
import 'package:huaben/features/chat/riverpod/chat_provider.dart';
import '../riverpod/character_provider.dart';

/// 角色管理屏幕 Widget
///
/// 作为角色功能的入口页面，显示角色卡片列表，
/// 支持选择角色、弹出创建/编辑引导、确认删除等交互。
class CharacterScreen extends ConsumerStatefulWidget {
  const CharacterScreen({super.key});

  @override
  ConsumerState<CharacterScreen> createState() => _CharacterScreenState();
}

/// 角色管理屏幕状态
///
/// 维护本地的角色列表缓存、世界书缓存和加载状态。
/// 通过 Riverpod 与全局角色状态保持同步。
class _CharacterScreenState extends ConsumerState<CharacterScreen> {
  /// 本地缓存的角色列表
  List<Character> _characters = [];
  /// 世界书缓存：角色ID → 该角色的世界书条目列表
  Map<int, List<WorldEntry>> _worldBooks = {};
  /// 是否正在加载数据
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    // 在首帧渲染后异步加载数据，避免在 build 期间触发 setState
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  /// 加载角色列表及关联的世界书数据
  ///
  /// 从数据库加载全部角色，再逐个拉取每个角色的世界书条目。
  /// 加载完成后更新本地状态以触发 UI 重建。
  Future<void> _load() async {
    final notifier = ref.read(characterProvider.notifier);
    await notifier.loadCharacters();
    final state = ref.read(characterProvider);
    setState(() => _characters = state.characters);

    // 加载每个角色的世界书条目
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

  /// 显示角色创建向导
  ///
  /// 以底部弹出面板方式展示三步向导，
  /// 完成后关闭面板并重新加载列表。
  void _showCreateWizard() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      enableDrag: false, // 禁用下滑关闭，防止误操作丢失未保存数据
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _CharacterWizard(onComplete: () {
        Navigator.pop(context);
        _load();
      }),
    );
  }

  /// 显示角色编辑向导
  ///
  /// [char] 要编辑的已有角色对象。
  /// 向导会预填充现有数据，传入已有的世界书条目以供修改。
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
              // 空状态提示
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
              // 角色卡片列表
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

  /// 构建单个角色卡片
  ///
  /// [char] 角色数据对象
  /// [isSelected] 该角色是否为当前选中角色
  /// [worldEntries] 该角色关联的世界书条目列表
  ///
  /// 卡片包含头像、名称、人格摘要、世界书标签以及编辑/删除操作菜单。
  Widget _buildCharacterCard(BuildContext context, Character char,
      bool isSelected, List<WorldEntry> worldEntries) {
    final theme = Theme.of(context);
    final notifier = ref.read(characterProvider.notifier);

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          // 选中状态显示高亮边框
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
                  // 头像：优先使用 avatar 字段，否则取名字首字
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
                            // 选中状态显示勾选图标
                            if (isSelected) ...[
                              const SizedBox(width: 6),
                              Icon(Icons.check_circle,
                                  size: 18,
                                  color: theme.colorScheme.primary),
                            ],
                          ],
                        ),
                        // 人格描述，最多显示2行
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
                  // 弹出菜单：编辑 / 删除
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
              // 展示世界书条目标签（仅在有条目时显示）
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
                        '\u{1F4D6} ${e.key}', // 📖 图标 + 条目名称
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

  /// 弹出删除确认对话框
  ///
  /// [char] 待删除的角色对象。
  /// 对话框包含取消和确认两个按钮，
  /// 确认后调用 notifier 执行删除并重新加载列表。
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

/// 角色创建/编辑向导（含世界书集成）
///
/// 使用三步引导式流程：
/// 1. 基础信息（名称、人格、头像、情绪映射）
/// 2. AI 辅助生成（可选，需配置 API）
/// 3. 世界书配置（世界观条目管理）
///
/// 通过底部弹出面板展示，占用约 92% 屏幕高度。
class _CharacterWizard extends ConsumerStatefulWidget {
  /// 编辑模式下传入的已有角色数据
  final Character? existing;
  /// 编辑模式下传入的已有世界书条目
  final List<WorldEntry> existingWorldEntries;
  /// 保存完成后的回调
  final VoidCallback onComplete;

  const _CharacterWizard({
    this.existing,
    this.existingWorldEntries = const [],
    required this.onComplete,
  });

  @override
  ConsumerState<_CharacterWizard> createState() => _CharacterWizardState();
}

/// 角色向导状态管理
///
/// 管理三步表单的文本控制器、世界书条目列表、AI 生成状态等。
/// 在编辑模式下预填充现有数据。
class _CharacterWizardState extends ConsumerState<_CharacterWizard> {
  /// 当前步骤索引 (0=基础信息, 1=AI生成, 2=世界书)
  int _step = 0;
  /// 角色名称输入控制器
  final _nameCtrl = TextEditingController();
  /// 人格描述输入控制器
  final _personalityCtrl = TextEditingController();
  /// 头像 Emoji 输入控制器
  final _avatarCtrl = TextEditingController();
  /// 自定义情绪映射 JSON 输入控制器
  final _exprCtrl = TextEditingController();

  /// 世界书条目数据列表
  final List<_WorldEntryData> _worldEntries = [];

  /// AI 生成是否正在进行中
  bool _aiGenerating = false;
  /// AI 生成的用户输入提示词
  String _genPrompt = '';

  @override
  void initState() {
    super.initState();
    // 编辑模式下预填充已有数据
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

  /// 通过 AI API 自动生成角色卡
  ///
  /// 使用用户输入的描述提示词，调用配置的 AI API（如 DeepSeek）
  /// 生成包含名称、人格、头像、世界书条目的 JSON 数据。
  /// 生成前检查 API 配置是否完整，生成结果自动填充到表单。
  Future<void> _aiGenerate() async {
    final prompt = _genPrompt.trim();
    if (prompt.isEmpty) return;

    setState(() => _aiGenerating = true);

    try {
      // 检查 API 是否已配置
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

      // 读取 API 配置参数
      final endpoint = await ApiConfig.getEndpoint();
      final apiKey = await ApiConfig.getApiKey();
      final model = await ApiConfig.getModel();

      // 创建 HTTP 客户端
      final dio = Dio(BaseOptions(
        connectTimeout: const Duration(seconds: 30),
        receiveTimeout: const Duration(seconds: 30),
      ));

      // 发送 AI 生成请求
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
      // 从 AI 回复中提取 JSON 块
      final jsonStart = content.indexOf('{');
      final jsonEnd = content.lastIndexOf('}');
      if (jsonStart >= 0 && jsonEnd > jsonStart) {
        final jsonStr = content.substring(jsonStart, jsonEnd + 1);
        final json = jsonDecode(jsonStr) as Map<String, dynamic>;
        // 将解析结果填充到表单控制器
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

  /// 保存角色数据到数据库
  ///
  /// 处理新建和编辑两种模式：
  /// - 新建模式：调用 notifier.addCharacter 后获取新角色 ID
  /// - 编辑模式：更新现有角色数据并删除旧世界书后重建
  /// 保存完成后保存世界书条目并通过 onComplete 回调通知父组件。
  Future<void> _save() async {
    // 必填字段校验
    if (_nameCtrl.text.trim().isEmpty || _personalityCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('名称和人格描述不能为空')),
      );
      return;
    }

    final notifier = ref.read(characterProvider.notifier);
    int charId;

    if (widget.existing != null) {
      // --- 编辑模式 ---
      charId = widget.existing!.id;
      // 更新角色基本信息
      await notifier.updateCharacter(widget.existing!.copyWith(
        name: _nameCtrl.text.trim(),
        personality: _personalityCtrl.text.trim(),
        // trim 后为空字符串视为 null，避免写入空 Value
        avatar: Value(_avatarCtrl.text.trim().isEmpty
            ? null
            : _avatarCtrl.text.trim()),
        expressionMap: Value(_exprCtrl.text.trim().isEmpty
            ? null
            : _exprCtrl.text.trim()),
      ));
      // 删除旧的世界书条目，准备重建
      final repo = ref.read(chatRepositoryProvider);
      if (repo != null) {
        final oldEntries = await repo.getWorldEntries(charId);
        for (final e in oldEntries) {
          await repo.deleteWorldEntry(e.id);
        }
      }
    } else {
      // --- 新建模式 ---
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
      // 获取新建角色的 ID（取列表最后一项）
      final state = ref.read(characterProvider);
      final newest = state.characters.isNotEmpty
          ? state.characters.last
          : null;
      charId = newest?.id ?? -1;
    }

    // 保存世界书条目（仅当 repo 可用且角色 ID 有效）
    final repo = ref.read(chatRepositoryProvider);
    if (repo != null && charId > 0) {
      for (final e in _worldEntries) {
        if (e.key.isNotEmpty && e.content.isNotEmpty) {
          await repo.addWorldEntry(
            characterId: charId,
            key: e.key,
            content: e.content,
            triggerMode: e.triggerMode,
            // "始终触发"模式下不需要 condition
            condition: e.triggerMode == 'always' ? null : e.condition,
          );
        }
      }
    }

    widget.onComplete();
  }

  /// 添加一条空白世界书条目到列表
  void _addWorldEntry() {
    setState(() => _worldEntries.add(_WorldEntryData()));
  }

  /// 移除指定位置的世界书条目
  ///
  /// [index] 要移除的条目的列表索引
  void _removeWorldEntry(int index) {
    setState(() => _worldEntries.removeAt(index));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      // 占约 92% 屏幕高度，留出顶部空间
      height: MediaQuery.of(context).size.height * 0.92,
      // 键盘弹起时向上位移
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Column(
        children: [
          // 步骤指示器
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
          // 可滚动的步骤内容区域
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: _buildStepContent(theme),
            ),
          ),
          // 底部操作按钮
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
            child: Row(
              children: [
                // 非第一步时显示"上一步"按钮
                if (_step > 0)
                  OutlinedButton(
                    onPressed: () => setState(() => _step--),
                    child: const Text('上一步'),
                  ),
                const Spacer(),
                // 非最后一步显示"下一步"，最后一步显示"保存/创建"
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

  /// 构建步骤指示器圆点
  ///
  /// [step] 该圆点对应的步骤编号
  /// [label] 步骤名称
  /// 已完成的步骤显示勾号，当前步骤高亮放大，未到达的步骤显示编号。
  Widget _stepDot(int step, String label) {
    final active = _step >= step; // 步骤是否已完成或当前
    final current = _step == step; // 是否为当前步骤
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

  /// 根据当前步骤返回对应的内容 Widget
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

  /// 第一步：基础信息表单
  ///
  /// 包含四个输入字段：
  /// - 角色名称（必填）
  /// - 人格描述（必填，多行）
  /// - 头像 Emoji（可选）
  /// - 自定义情绪映射 JSON（可选）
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
            hintText: '例如：\u{1F338} 或 \u{1F467}',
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
            hintText: '{"开心":"\u{1F389}","悲伤":"\u{1F494}"}',
            border:
                OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            prefixIcon: const Icon(Icons.emoji_emotions),
          ),
        ),
      ],
    );
  }

  /// 第二步：AI 辅助生成
  ///
  /// 提供文本输入框用于描述期望的角色特征，
  /// 点击按钮后调用 AI API 自动生成角色卡数据。
  /// 下方展示生成结果的预览卡片。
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
            // 生成中禁用按钮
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
        // 生成结果预览卡片（仅在有内容时显示）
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
                              ? _nameCtrl.text[0] // 取名字首字作为头像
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

  /// 第三步：世界书配置
  ///
  /// 管理角色关联的世界观设定条目。
  /// 每条条目包含：名称、详细描述、触发模式（关键词/场景/始终）。
  /// 支持添加、删除条目，条目以卡片形式展示。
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
          // 为每个世界书条目构建编辑卡片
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
                        // 触发模式切换标签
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
                    // 非"始终"模式下显示触发条件输入框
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

  /// 构建触发模式切换标签
  ///
  /// [e] 世界书条目数据对象。
  /// 点击可循环切换触发模式：keyword → scene → always → keyword
  Widget _triggerChip(_WorldEntryData e) {
    return GestureDetector(
      onTap: () {
        final modes = ['keyword', 'scene', 'always'];
        // 循环取下一个模式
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
          // 根据当前模式显示对应的图标和标签
          switch (e.triggerMode) {
            'keyword' => '\u{1F511} 关键词',
            'scene' => '\u{1F3AC} 场景',
            _ => '\u{1F4CC} 始终',
          },
          style: const TextStyle(fontSize: 10),
        ),
      ),
    );
  }
}

/// 世界书条目数据模型
///
/// 用于向导内部的世界书条目管理，所有字段均为可变的 String，
/// 方便直接在 TextField 的 onChanged 回调中双向绑定。
class _WorldEntryData {
  /// 条目名称/键
  String key;
  /// 条目详细内容
  String content;
  /// 触发模式：keyword（关键词触发）| scene（场景触发）| always（始终触发）
  String triggerMode;
  /// 触发条件 JSON 字符串，always 模式下为空
  String condition;

  /// 构造世界书条目数据
  ///
  /// [key] 默认为空字符串
  /// [content] 默认为空字符串
  /// [triggerMode] 默认为 'keyword'
  /// [condition] 默认为空字符串
  _WorldEntryData({
    this.key = '',
    this.content = '',
    this.triggerMode = 'keyword',
    this.condition = '',
  });
}
