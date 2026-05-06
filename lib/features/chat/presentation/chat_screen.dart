/// 聊天界面主屏幕。
///
/// 本文件实现聊天功能的完整 UI 界面，包含：
/// - 顶部应用栏（角色信息、模型选择、设置入口）
/// - 消息列表（含历史消息和流式预览）
/// - 打字动画指示器
/// - 表情选择器栏
/// - 底部输入栏（文本输入、表情切换、发送/停止按钮）
///
/// 设计决策：
/// - 使用 ConsumerStatefulWidget 绑定 Riverpod 状态管理
/// - 通过 ref.listen 监听错误状态并展示 SnackBar
/// - 情绪颜色映射为背景渐变提供视觉反馈
/// - 模型选择器使用 BottomSheet 弹窗形式呈现
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'message_bubble.dart';
import 'emoji_picker.dart';
import '../riverpod/chat_provider.dart';
import 'package:huaben/core/api/api_config.dart';
import 'package:huaben/core/database/database.dart';
import 'package:huaben/core/expression_map.dart';
import 'package:huaben/features/chat/data/chat_repository.dart';
import 'package:huaben/features/settings/presentation/api_settings_screen.dart';
import 'package:huaben/features/characters/riverpod/character_provider.dart';

/// 聊天主屏幕 StatefulWidget。
///
/// 接收一个 [conversationId] 参数确定要加载的会话。
/// 使用 Riverpod 的 ConsumerStatefulWidget 以访问 ref 对象。
class ChatScreen extends ConsumerStatefulWidget {
  /// 要加载的会话数据库 ID
  final int conversationId;

  const ChatScreen({super.key, required this.conversationId});

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

/// 聊天主屏幕的状态管理类。
///
/// 管理输入框控制器、滚动控制器、焦点节点、
/// 表情选择器显示状态、世界条目列表等 UI 级别的状态。
class _ChatScreenState extends ConsumerState<ChatScreen> {
  /// 文本输入框控制器
  final _textCtrl = TextEditingController();

  /// 消息列表滚动控制器
  final _scrollCtrl = ScrollController();

  /// 输入框焦点节点，用于控制键盘显隐
  final _focusNode = FocusNode();

  /// 是否显示表情选择器面板
  bool _showPicker = false;

  /// 情绪表情映射服务实例
  final _expressionMap = ExpressionMap();

  /// 当前角色激活的世界条目列表
  List<WorldEntry> _worldEntries = [];

  /// 是否已完成初始数据加载
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _init();
  }

  /// 初始化：加载会话消息和世界条目
  Future<void> _init() async {
    final notifier = ref.read(chatProvider.notifier);
    await notifier.loadConversation(widget.conversationId);
    await _loadWorldEntries();
  }

  /// 加载当前选中角色的激活世界条目列表。
  ///
  /// 从 characterProvider 获取选中角色，然后通过仓库查询激活的世界条目。
  /// 失败时静默处理，不影响主流程。
  Future<void> _loadWorldEntries() async {
    final charState = ref.read(characterProvider);
    if (charState.selectedCharacter == null) return;
    final repo = ref.read(chatRepositoryProvider);
    if (repo != null) {
      try {
        final entries = await repo.getActiveWorldEntries(charState.selectedCharacter!.id);
        if (mounted) setState(() => _worldEntries = entries);
      } catch (_) {}
    }
  }

  @override
  void dispose() {
    _textCtrl.dispose();
    _scrollCtrl.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  /// 发送用户消息。
  ///
  /// 执行流程：
  /// 1. 验证输入非空
  /// 2. 检查是否选中角色，未选择时提示用户
  /// 3. 调用 ChatNotifier.sendMessage 发送消息
  /// 4. 清空输入框、关闭表情面板、滚动到底部
  void _send() {
    final text = _textCtrl.text.trim();
    if (text.isEmpty) return;
    final char = ref.read(characterProvider).selectedCharacter;
    if (char == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('请先在「角色」Tab创建角色'), duration: Duration(seconds: 2)),
      );
      return;
    }
    ref.read(chatProvider.notifier).sendMessage(text, char.personality, worldEntries: _worldEntries);
    _textCtrl.clear();
    setState(() => _showPicker = false);
    _scrollLater();
  }

  /// 延迟滚动到列表底部。
  ///
  /// 使用 addPostFrameCallback 确保在布局完成后执行滚动，
  /// 避免在构建过程中操作滚动位置导致的异常。
  void _scrollLater() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(_scrollCtrl.position.maxScrollExtent,
            duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
      }
    });
  }

  /// 构建主界面。
  ///
  /// 监听 [chatProvider] 状态变化以：
  /// - 展示错误 SnackBar
  /// - 自动滚动到底部
  /// - 根据最新助手消息情绪动态更新背景色
  @override
  Widget build(BuildContext context) {
    final chat = ref.watch(chatProvider);
    final char = ref.watch(characterProvider).selectedCharacter;
    final theme = Theme.of(context);

    // 监听聊天状态变化，处理错误提示和自动滚动
    ref.listen(chatProvider, (prev, next) {
      if (next.errorMessage != null && prev?.errorMessage != next.errorMessage) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(next.errorMessage!),
          backgroundColor: theme.colorScheme.error,
          duration: const Duration(seconds: 3),
          action: SnackBarAction(
            label: '关闭', textColor: theme.colorScheme.onError,
            onPressed: () => ref.read(chatProvider.notifier).clearError(),
          ),
        ));
      }
      _scrollLater();
    });

    // 根据当前情绪计算背景色
    final aiBubbleTint = _emotionTint(chat);

    return GestureDetector(
      // 点击空白区域关闭键盘和表情选择器
      onTap: () { _focusNode.unfocus(); setState(() => _showPicker = false); },
      child: Scaffold(
        appBar: _buildAppBar(theme, char),
        body: Container(
          // 根据情绪着色添加微妙的渐变背景
          decoration: BoxDecoration(gradient: LinearGradient(
            begin: Alignment.topCenter, end: Alignment.bottomCenter,
            colors: [aiBubbleTint.withValues(alpha: 0.05), theme.colorScheme.surface],
          )),
          child: SafeArea(
            child: Column(children: [
              // 消息列表区域（可滚动）
              Expanded(child: _buildBody(theme, chat, char)),
              // 打字动画指示器
              if (chat.isLoading)
                _typingBar(theme, char?.name ?? 'AI'),
              // 表情选择器面板
              if (_showPicker)
                EmojiPicker(onEmojiSelected: (e) {
                  _textCtrl.text += e;
                  // 插入表情后保持光标在末尾
                  _textCtrl.selection = TextSelection.fromPosition(
                      TextPosition(offset: _textCtrl.text.length));
                }),
              // 底部输入栏
              _inputBar(theme, chat),
            ]),
          ),
        ),
      ),
    );
  }

  /// 构建顶部应用栏。
  ///
  /// 包含：
  /// - 返回按钮
  /// - 标题栏（角色头像 + 名称，可点击切换模型）
  /// - 当前模型标签
  /// - 设置按钮（跳转 API 配置页）
  PreferredSizeWidget _buildAppBar(ThemeData theme, Character? char) {
    return AppBar(
      backgroundColor: theme.colorScheme.surface.withValues(alpha: 0.9),
      leading: IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => Navigator.pop(context)),
      title: GestureDetector(
        onTap: _showModelPicker,
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          CircleAvatar(radius: 14, backgroundColor: theme.colorScheme.primaryContainer,
            child: Text(char?.avatar ?? char?.name[0] ?? '?',
                style: TextStyle(fontSize: 12, color: theme.colorScheme.onPrimaryContainer))),
          const SizedBox(width: 8),
          Flexible(child: Text(char?.name ?? '角色', style: const TextStyle(fontSize: 16), overflow: TextOverflow.ellipsis)),
          const SizedBox(width: 6),
          // 下拉箭头提示可点击
          Icon(Icons.expand_more, size: 18, color: theme.colorScheme.onSurface.withValues(alpha: 0.4)),
        ]),
      ),
      actions: [
        _buildModelChip(theme),
        IconButton(icon: const Icon(Icons.settings_outlined, size: 22),
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ApiSettingsScreen()))),
      ],
    );
  }

  /// 构建当前模型名称标签。
  ///
  /// 通过 FutureBuilder 异步获取当前模型名，显示在 AppBar 右侧。
  /// 模型名称超过 12 个字符时截断并追加省略号。
  Widget _buildModelChip(ThemeData theme) {
    return FutureBuilder<String>(
      future: ApiConfig.getModel(),
      builder: (_, snap) {
        final model = snap.data ?? '';
        final display = model.length > 12 ? '${model.substring(0, 12)}...' : model;
        return GestureDetector(
          onTap: _showModelPicker,
          child: Container(
            margin: const EdgeInsets.only(right: 4),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: theme.colorScheme.primaryContainer.withValues(alpha: 0.5),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(display, style: TextStyle(fontSize: 11, color: theme.colorScheme.primary, fontWeight: FontWeight.w600)),
          ),
        );
      },
    );
  }

  /// 显示模型选择器弹窗。
  ///
  /// 使用 BottomSheet 呈现，顶部圆角 20dp，内部展示模型列表和提供商切换。
  void _showModelPicker() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => _ModelPickerSheet(onModelChanged: () => setState(() {})),
    );
  }

  /// 构建消息列表主体区域。
  ///
  /// 无消息时展示引导界面（大表情 + 提示文字）。
  /// 有消息时使用 ListView.builder 构建，末尾可能附加一条流式预览气泡。
  Widget _buildBody(ThemeData theme, ChatState chat, Character? char) {
    final hasContent = chat.messages.isNotEmpty || chat.isLoading;
    if (!hasContent) {
      // 空状态：引导用户开始对话
      return Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
        Text(char?.avatar ?? '💬', style: const TextStyle(fontSize: 56)),
        const SizedBox(height: 12),
        Text('开始对话吧 ✨', style: TextStyle(fontSize: 16, color: theme.colorScheme.onSurface.withValues(alpha: 0.4))),
      ]));
    }

    return ListView.builder(
      controller: _scrollCtrl,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
      // 正在加载时额外添加一个占位项用于展示流式预览
      itemCount: chat.messages.length + (chat.isLoading ? 1 : 0),
      itemBuilder: (ctx, i) {
        if (i < chat.messages.length) {
          // 已确认的历史消息
          final m = chat.messages[i];
          return MessageBubble(content: m.content, role: m.role, emotion: m.emotion,
              reasoning: m.reasoning, characterAvatar: char?.avatar ?? char?.name[0] ?? '?');
        }
        // 流式预览气泡：展示正在接收中的内容
        return MessageBubble(
          content: chat.streamingContent.isEmpty ? '...' : chat.streamingContent,
          role: 'assistant', emotion: chat.streamingEmotion,
          reasoning: chat.streamingReasoning.isEmpty ? null : chat.streamingReasoning,
          characterAvatar: char?.avatar ?? char?.name[0] ?? '?');
      },
    );
  }

  /// 构建"正在输入..."动画指示器。
  ///
  /// 使用 TweenAnimationBuilder 驱动三个圆点的透明度循环动画，
  /// 模拟对方正在打字的效果，下方显示角色名称和提示文字。
  Widget _typingBar(ThemeData theme, String name) {
    return Padding(
      padding: const EdgeInsets.only(left: 16, bottom: 4),
      child: Row(children: [
        TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1), duration: const Duration(milliseconds: 800),
          builder: (_, v, __) => Row(mainAxisSize: MainAxisSize.min, children: List.generate(3, (i) {
            // 每个圆点的透明度根据动画值偏移计算，形成波浪效果
            final d = (v * 3 - i).clamp(0.0, 1.0);
            return Padding(padding: const EdgeInsets.symmetric(horizontal: 2),
              child: Container(width: 6, height: 6, decoration: BoxDecoration(shape: BoxShape.circle,
                  color: theme.colorScheme.primary.withValues(alpha: 0.3 + d * 0.7))));
          })),
        ),
        const SizedBox(width: 8),
        Text('$name 正在回复...', style: TextStyle(fontSize: 12, color: theme.colorScheme.primary, fontStyle: FontStyle.italic)),
      ]),
    );
  }

  /// 构建底部输入栏。
  ///
  /// 包含三个区域：
  /// - 左侧：表情/键盘切换按钮
  /// - 中间：文本输入框（支持多行，最多 4 行）
  /// - 右侧：发送按钮（加载中时变为停止按钮）
  Widget _inputBar(ThemeData theme, ChatState chat) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(color: theme.colorScheme.surface.withValues(alpha: 0.95),
        border: Border(top: BorderSide(color: theme.dividerColor.withValues(alpha: 0.15)))),
      child: Row(children: [
        // 表情/键盘切换按钮
        IconButton(icon: Icon(_showPicker ? Icons.keyboard : Icons.emoji_emotions, size: 22),
            onPressed: () => setState(() { _showPicker = !_showPicker; (_showPicker ? _focusNode.unfocus() : _focusNode.requestFocus()); })),
        // 文本输入区域：圆角容器包裹 TextField
        Expanded(child: Container(
          decoration: BoxDecoration(color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5), borderRadius: BorderRadius.circular(22)),
          child: TextField(
            controller: _textCtrl, focusNode: _focusNode, style: const TextStyle(fontSize: 15),
            decoration: const InputDecoration(hintText: '输入消息...', hintStyle: TextStyle(fontSize: 15),
                border: InputBorder.none, contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 10)),
            textInputAction: TextInputAction.send, onSubmitted: (_) => _send(),
            minLines: 1, maxLines: 4, enabled: chat.canSend,
          ),
        )),
        const SizedBox(width: 6),
        // 发送/停止按钮：根据加载状态切换图标
        Material(color: theme.colorScheme.primary, borderRadius: BorderRadius.circular(20),
          child: InkWell(borderRadius: BorderRadius.circular(20),
            onTap: chat.isLoading ? () => ref.read(chatProvider.notifier).stopStream() : _send,
            child: Padding(padding: const EdgeInsets.all(10),
              child: Icon(chat.isLoading ? Icons.stop : Icons.send, size: 20, color: theme.colorScheme.onPrimary)))),
      ]),
    );
  }

  /// 根据聊天状态中的最新助手消息情绪返回对应的主题色。
  ///
  /// [chat]：当前聊天状态
  /// 返回：对应情绪的颜色值
  ///
  /// 情绪到颜色的映射规则：
  /// - 开心、爱意、感激、期待 -> 橙色（暖色系，正面情绪）
  /// - 悲伤、失望 -> 蓝灰色（冷色系，负面情绪）
  /// - 生气、厌恶 -> 红色（警示色，激烈情绪）
  /// - 默认 -> 蓝色（中性色）
  Color _emotionTint(ChatState chat) {
    // 获取最后一条有情绪标签的助手消息
    final last = chat.messages.where((m) => m.role == 'assistant' && m.emotion != null).lastOrNull;
    return switch (last?.emotion) {
      '开心' || '爱意' || '感激' || '期待' => Colors.orange,
      '悲伤' || '失望' => Colors.blueGrey,
      '生气' || '厌恶' => Colors.red,
      _ => Colors.blue,
    };
  }
}

/// 模型选择器 BottomSheet 组件。
///
/// 展示可选的 AI 服务提供商及其模型列表，支持：
/// - 提供商切换（DeepSeek、OpenAI 等）
/// - 模型选择（包括带思维链标签的模型）
/// - 自定义模型名称输入
class _ModelPickerSheet extends StatefulWidget {
  /// 模型更改后的回调，用于刷新父组件
  final VoidCallback onModelChanged;

  const _ModelPickerSheet({required this.onModelChanged});

  @override
  State<_ModelPickerSheet> createState() => _ModelPickerSheetState();
}

/// 模型选择器的状态管理类。
class _ModelPickerSheetState extends State<_ModelPickerSheet> {
  /// 当前选中的提供商名称
  String _provider = 'DeepSeek';

  /// 当前选中的模型标识符
  String _model = '';

  /// 自定义模型名称（用户手动输入时使用）
  String _customModel = '';

  /// 是否启用自定义模型输入模式
  bool _custom = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  /// 加载当前保存的模型和提供商设置。
  ///
  /// 优先尝试匹配预设模型列表，若未匹配到则切换到自定义模式。
  Future<void> _load() async {
    final m = await ApiConfig.getModel();
    final p = await ApiConfig.getProvider();
    bool found = false;
    // 遍历所有预设提供商的模型列表尝试匹配
    for (final prov in allProviders) {
      for (final mod in prov.models) {
        if (mod.modelId == m) { _provider = prov.name; _model = m; found = true; break; }
      }
      if (found) break;
    }
    // 未匹配到预设模型时进入自定义模式
    if (!found) { _custom = true; _customModel = m; _model = m; }
    setState(() { _provider = p; if (!found) _provider = p; });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final models = ApiConfig.getModelsForProvider(_provider);

    return Container(
      padding: const EdgeInsets.all(20),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        // 顶部拖拽指示条
        Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(2)))),
        const SizedBox(height: 16),
        const Text('切换模型', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 4),
        Text('切换后立即对新消息生效', style: TextStyle(fontSize: 12, color: theme.colorScheme.onSurface.withValues(alpha: 0.5))),
        const SizedBox(height: 12),

        // Provider selector
        // 提供商选择器：水平滚动的 FilterChip 列表
        SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(
          children: allProviders.map((p) {
            final sel = _provider == p.name;
            return Padding(padding: const EdgeInsets.only(right: 8),
              child: FilterChip(
                label: Text('${p.emoji} ${p.name}'),
                selected: sel,
                onSelected: (_) { ApiConfig.applyProvider(p); setState(() { _provider = p.name; _custom = false; if (p.models.isNotEmpty) _model = p.models.first.modelId; }); },
              ));
          }).toList(),
        )),
        const SizedBox(height: 12),

        // 模型列表（非自定义模式时显示）
        if (!_custom) ...[
          ...models.map((m) {
            final sel = _model == m.modelId;
            return ListTile(
              title: Row(children: [
                Text(m.name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
                // 具有推理能力的模型显示"思维链"标签
                if (m.hasReasoning) ...[const SizedBox(width: 6),
                  Container(padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2), decoration: BoxDecoration(color: Colors.amber.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(6)),
                    child: const Text('思维链', style: TextStyle(fontSize: 10, color: Colors.amber)))],
              ]),
              subtitle: Text(m.description, style: const TextStyle(fontSize: 12)),
              trailing: sel ? Icon(Icons.check_circle, color: theme.colorScheme.primary, size: 20) : null,
              // 选择模型后立即应用并关闭弹窗
              onTap: () { ApiConfig.applyModel(m.modelId); setState(() => _model = m.modelId); widget.onModelChanged(); Navigator.pop(context); },
            );
          }),
        ],

        // 自定义模型开关和输入框
        SwitchListTile(title: const Text('自定义模型'), value: _custom, onChanged: (v) => setState(() => _custom = v), contentPadding: EdgeInsets.zero),
        if (_custom)
          TextField(
            decoration: InputDecoration(hintText: '输入模型名称', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12))),
            onChanged: (v) => _customModel = v,
            onSubmitted: (v) async { await ApiConfig.setModel(v.trim()); widget.onModelChanged(); Navigator.pop(context); },
          ),

        const SizedBox(height: 8),
      ]),
    );
  }
}
