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

class ChatScreen extends ConsumerStatefulWidget {
  final int conversationId;
  const ChatScreen({super.key, required this.conversationId});

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  final _textCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  final _focusNode = FocusNode();
  bool _showPicker = false;
  final _expressionMap = ExpressionMap();
  List<WorldEntry> _worldEntries = [];
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    final notifier = ref.read(chatProvider.notifier);
    await notifier.loadConversation(widget.conversationId);
    await _loadWorldEntries();
  }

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

  void _scrollLater() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(_scrollCtrl.position.maxScrollExtent,
            duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final chat = ref.watch(chatProvider);
    final char = ref.watch(characterProvider).selectedCharacter;
    final theme = Theme.of(context);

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

    final aiBubbleTint = _emotionTint(chat);

    return GestureDetector(
      onTap: () { _focusNode.unfocus(); setState(() => _showPicker = false); },
      child: Scaffold(
        appBar: _buildAppBar(theme, char),
        body: Container(
          decoration: BoxDecoration(gradient: LinearGradient(
            begin: Alignment.topCenter, end: Alignment.bottomCenter,
            colors: [aiBubbleTint.withValues(alpha: 0.05), theme.colorScheme.surface],
          )),
          child: SafeArea(
            child: Column(children: [
              Expanded(child: _buildBody(theme, chat, char)),
              if (chat.isLoading)
                _typingBar(theme, char?.name ?? 'AI'),
              if (_showPicker)
                EmojiPicker(onEmojiSelected: (e) {
                  _textCtrl.text += e;
                  _textCtrl.selection = TextSelection.fromPosition(
                      TextPosition(offset: _textCtrl.text.length));
                }),
              _inputBar(theme, chat),
            ]),
          ),
        ),
      ),
    );
  }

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

  void _showModelPicker() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => _ModelPickerSheet(onModelChanged: () => setState(() {})),
    );
  }

  Widget _buildBody(ThemeData theme, ChatState chat, Character? char) {
    final hasContent = chat.messages.isNotEmpty || chat.isLoading;
    if (!hasContent) {
      return Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
        Text(char?.avatar ?? '💬', style: const TextStyle(fontSize: 56)),
        const SizedBox(height: 12),
        Text('开始对话吧 ✨', style: TextStyle(fontSize: 16, color: theme.colorScheme.onSurface.withValues(alpha: 0.4))),
      ]));
    }

    return ListView.builder(
      controller: _scrollCtrl,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
      itemCount: chat.messages.length + (chat.isLoading ? 1 : 0),
      itemBuilder: (ctx, i) {
        if (i < chat.messages.length) {
          final m = chat.messages[i];
          return MessageBubble(content: m.content, role: m.role, emotion: m.emotion,
              reasoning: m.reasoning, characterAvatar: char?.avatar ?? char?.name[0] ?? '?');
        }
        return MessageBubble(
          content: chat.streamingContent.isEmpty ? '...' : chat.streamingContent,
          role: 'assistant', emotion: chat.streamingEmotion,
          reasoning: chat.streamingReasoning.isEmpty ? null : chat.streamingReasoning,
          characterAvatar: char?.avatar ?? char?.name[0] ?? '?');
      },
    );
  }

  Widget _typingBar(ThemeData theme, String name) {
    return Padding(
      padding: const EdgeInsets.only(left: 16, bottom: 4),
      child: Row(children: [
        TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1), duration: const Duration(milliseconds: 800),
          builder: (_, v, __) => Row(mainAxisSize: MainAxisSize.min, children: List.generate(3, (i) {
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

  Widget _inputBar(ThemeData theme, ChatState chat) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(color: theme.colorScheme.surface.withValues(alpha: 0.95),
        border: Border(top: BorderSide(color: theme.dividerColor.withValues(alpha: 0.15)))),
      child: Row(children: [
        IconButton(icon: Icon(_showPicker ? Icons.keyboard : Icons.emoji_emotions, size: 22),
            onPressed: () => setState(() { _showPicker = !_showPicker; (_showPicker ? _focusNode.unfocus() : _focusNode.requestFocus()); })),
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
        Material(color: theme.colorScheme.primary, borderRadius: BorderRadius.circular(20),
          child: InkWell(borderRadius: BorderRadius.circular(20),
            onTap: chat.isLoading ? () => ref.read(chatProvider.notifier).stopStream() : _send,
            child: Padding(padding: const EdgeInsets.all(10),
              child: Icon(chat.isLoading ? Icons.stop : Icons.send, size: 20, color: theme.colorScheme.onPrimary)))),
      ]),
    );
  }

  Color _emotionTint(ChatState chat) {
    final last = chat.messages.where((m) => m.role == 'assistant' && m.emotion != null).lastOrNull;
    return switch (last?.emotion) {
      '开心' || '爱意' || '感激' || '期待' => Colors.orange,
      '悲伤' || '失望' => Colors.blueGrey,
      '生气' || '厌恶' => Colors.red,
      _ => Colors.blue,
    };
  }
}

class _ModelPickerSheet extends StatefulWidget {
  final VoidCallback onModelChanged;
  const _ModelPickerSheet({required this.onModelChanged});

  @override
  State<_ModelPickerSheet> createState() => _ModelPickerSheetState();
}

class _ModelPickerSheetState extends State<_ModelPickerSheet> {
  String _provider = 'DeepSeek';
  String _model = '';
  String _customModel = '';
  bool _custom = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final m = await ApiConfig.getModel();
    final p = await ApiConfig.getProvider();
    bool found = false;
    for (final prov in allProviders) {
      for (final mod in prov.models) {
        if (mod.modelId == m) { _provider = prov.name; _model = m; found = true; break; }
      }
      if (found) break;
    }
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
        Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(2)))),
        const SizedBox(height: 16),
        const Text('切换模型', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 4),
        Text('切换后立即对新消息生效', style: TextStyle(fontSize: 12, color: theme.colorScheme.onSurface.withValues(alpha: 0.5))),
        const SizedBox(height: 12),

        // Provider selector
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

        if (!_custom) ...[
          ...models.map((m) {
            final sel = _model == m.modelId;
            return ListTile(
              title: Row(children: [
                Text(m.name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
                if (m.hasReasoning) ...[const SizedBox(width: 6),
                  Container(padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2), decoration: BoxDecoration(color: Colors.amber.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(6)),
                    child: const Text('思维链', style: TextStyle(fontSize: 10, color: Colors.amber)))],
              ]),
              subtitle: Text(m.description, style: const TextStyle(fontSize: 12)),
              trailing: sel ? Icon(Icons.check_circle, color: theme.colorScheme.primary, size: 20) : null,
              onTap: () { ApiConfig.applyModel(m.modelId); setState(() => _model = m.modelId); widget.onModelChanged(); Navigator.pop(context); },
            );
          }),
        ],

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
