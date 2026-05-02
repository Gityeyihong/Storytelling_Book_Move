import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:huaben/core/database/database.dart';
import 'package:huaben/features/chat/data/chat_repository.dart';
import 'package:huaben/features/chat/presentation/chat_screen.dart';
import 'package:huaben/features/chat/riverpod/chat_provider.dart';
import 'package:huaben/features/characters/riverpod/character_provider.dart';

class ConversationListScreen extends ConsumerStatefulWidget {
  const ConversationListScreen({super.key});

  @override
  ConsumerState<ConversationListScreen> createState() =>
      _ConversationListScreenState();
}

class _ConversationListScreenState
    extends ConsumerState<ConversationListScreen>
    with WidgetsBindingObserver {
  List<Conversation> _conversations = [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadConversations());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _loadConversations();
    }
  }

  Future<void> _loadConversations() async {
    final charState = ref.read(characterProvider);
    final chatNotifier = ref.read(chatProvider.notifier);
    final repo = chatNotifier.repo;
    if (repo == null || charState.selectedCharacter == null) return;

    final convs =
        await repo.getConversations(charState.selectedCharacter!.id);
    setState(() => _conversations = convs);
  }

  Future<void> _startNewConversation() async {
    final charState = ref.read(characterProvider);
    if (charState.selectedCharacter == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('请先在「联系人」页选择角色')),
      );
      return;
    }
    final notifier = ref.read(chatProvider.notifier);
    final id =
        await notifier.createConversation(charState.selectedCharacter!.id);
    if (id > 0 && mounted) {
      Navigator.of(context)
          .push(
            MaterialPageRoute(
              builder: (_) => ChatScreen(conversationId: id),
            ),
          )
          .then((_) => _loadConversations());
    }
  }

  Future<void> _openConversation(Conversation conv) async {
    final notifier = ref.read(chatProvider.notifier);
    await notifier.loadConversation(conv.id);
    if (mounted) {
      Navigator.of(context)
          .push(
            MaterialPageRoute(
              builder: (_) => ChatScreen(conversationId: conv.id),
            ),
          )
          .then((_) => _loadConversations());
    }
  }

  Future<void> _deleteConversation(Conversation conv) async {
    final notifier = ref.read(chatProvider.notifier);
    await notifier.repo?.deleteConversation(conv.id);
    notifier.newConversation();
    await _loadConversations();
  }

  @override
  Widget build(BuildContext context) {
    final charState = ref.watch(characterProvider);
    final theme = Theme.of(context);

    // Reload conversations when selected character changes
    ref.listen(characterProvider, (prev, next) {
      if (prev?.selectedCharacter?.id != next.selectedCharacter?.id) {
        _loadConversations();
      }
    });

    return Scaffold(
      appBar: AppBar(
        title: Text(charState.selectedCharacter?.name ?? '话本'),
        centerTitle: true,
        backgroundColor: theme.colorScheme.surface.withValues(alpha: 0.9),
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.add_comment),
            tooltip: '新对话',
            onPressed: _startNewConversation,
          ),
        ],
      ),
      body: charState.selectedCharacter == null
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('💬', style: TextStyle(fontSize: 56)),
                  const SizedBox(height: 12),
                  const Text('请先在「联系人」Tab 选择角色',
                      style: TextStyle(color: Colors.grey, fontSize: 15)),
                ],
              ),
            )
          : _conversations.isEmpty
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text('📭', style: TextStyle(fontSize: 48)),
                      const SizedBox(height: 12),
                      const Text('还没有对话',
                          style: TextStyle(color: Colors.grey, fontSize: 16)),
                      const SizedBox(height: 4),
                      const Text('点击右上角开始新对话',
                          style: TextStyle(color: Colors.grey, fontSize: 13)),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _loadConversations,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(12),
                    itemCount: _conversations.length,
                    itemBuilder: (context, index) {
                      final conv = _conversations[index];
                      return _buildConversationCard(theme, conv);
                    },
                  ),
                ),
    );
  }

  Widget _buildConversationCard(ThemeData theme, Conversation conv) {
    final isActive = ref.watch(chatProvider).currentConversationId == conv.id;
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: isActive
              ? theme.colorScheme.primary.withValues(alpha: 0.5)
              : Colors.transparent,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => _openConversation(conv),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: theme.colorScheme.primaryContainer,
                child: Icon(Icons.chat_bubble,
                    color: theme.colorScheme.onPrimaryContainer, size: 22),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(conv.title,
                        style: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w500)),
                    const SizedBox(height: 4),
                    Text(
                      _formatDate(conv.createdAt),
                      style: TextStyle(
                          fontSize: 12,
                          color: theme.colorScheme.onSurface
                              .withValues(alpha: 0.5)),
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.delete_outline, size: 20),
                color: Colors.red.withValues(alpha: 0.5),
                onPressed: () => _deleteConversation(conv),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatDate(DateTime dt) {
    final now = DateTime.now();
    final diff = now.difference(dt);
    if (diff.inMinutes < 60) return '${diff.inMinutes}分钟前';
    if (diff.inHours < 24) return '${diff.inHours}小时前';
    return '${dt.month}/${dt.day} ${dt.hour}:${dt.minute.toString().padLeft(2, '0')}';
  }
}
