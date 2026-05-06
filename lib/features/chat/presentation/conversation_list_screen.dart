/// 对话列表界面
///
/// 展示当前选中角色的所有历史对话记录。
/// 支持以下功能：
/// - 根据选中的角色加载对应对话列表
/// - 创建新对话（自动跳转到聊天界面）
/// - 打开已有对话继续聊天
/// - 删除对话记录
/// - 下拉刷新列表
/// - 应用恢复前台时自动刷新
///
/// 设计决策：
/// - 使用 ConsumerStatefulWidget 以响应式监听角色选中变化
/// - 实现 WidgetsBindingObserver 监听应用生命周期，恢复时自动刷新
/// - 角色选中变化时通过 ref.listen 自动触发列表重新加载
/// - 使用 RefreshIndicator 提供下拉刷新体验

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:huaben/core/database/database.dart';
import 'package:huaben/features/chat/data/chat_repository.dart';
import 'package:huaben/features/chat/presentation/chat_screen.dart';
import 'package:huaben/features/chat/riverpod/chat_provider.dart';
import 'package:huaben/features/characters/riverpod/character_provider.dart';

/// 对话列表页面 Widget
///
/// 作为聊天功能的入口页面，展示当前角色下所有对话。
class ConversationListScreen extends ConsumerStatefulWidget {
  const ConversationListScreen({super.key});

  @override
  ConsumerState<ConversationListScreen> createState() =>
      _ConversationListScreenState();
}

/// 对话列表页面状态
///
/// 实现 WidgetsBindingObserver 以响应应用前后台切换，
/// 在应用恢复前台时自动刷新对话列表。
/// 通过 Riverpod 监听角色选中变化来联动更新。
class _ConversationListScreenState
    extends ConsumerState<ConversationListScreen>
    with WidgetsBindingObserver {
  /// 当前角色下的对话列表缓存
  List<Conversation> _conversations = [];

  @override
  void initState() {
    super.initState();
    // 注册应用生命周期监听
    WidgetsBinding.instance.addObserver(this);
    // 首帧渲染后加载对话列表
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadConversations());
  }

  @override
  void dispose() {
    // 移除生命周期监听防止内存泄漏
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// 应用生命周期状态变化回调
  ///
  /// 当应用从后台恢复到前台（resumed）时，
  /// 自动刷新对话列表以获取最新数据。
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _loadConversations();
    }
  }

  /// 加载当前选中角色的对话列表
  ///
  /// 从聊天仓库获取指定角色的所有对话记录，
  /// 按创建时间倒序排列。
  /// 如果没有选中角色或仓库不可用，则直接返回。
  Future<void> _loadConversations() async {
    final charState = ref.read(characterProvider);
    final chatNotifier = ref.read(chatProvider.notifier);
    final repo = chatNotifier.repo;
    if (repo == null || charState.selectedCharacter == null) return;

    final convs =
        await repo.getConversations(charState.selectedCharacter!.id);
    setState(() => _conversations = convs);
  }

  /// 创建新对话并跳转到聊天界面
  ///
  /// 校验是否有选中角色，无选中时提示用户先选择角色。
  /// 创建成功后导航到 [ChatScreen]，返回后刷新列表。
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
          // 从聊天页返回后刷新列表（可能在聊天中创建了新对话）
          .then((_) => _loadConversations());
    }
  }

  /// 打开已有对话
  ///
  /// [conv] 要打开的对话对象。
  /// 先加载对话消息历史，再导航到 [ChatScreen]。
  /// 返回后刷新列表以更新任何变更。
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

  /// 删除指定对话
  ///
  /// [conv] 要删除的对话对象。
  /// 删除后重置聊天状态并刷新列表。
  Future<void> _deleteConversation(Conversation conv) async {
    final notifier = ref.read(chatProvider.notifier);
    await notifier.repo?.deleteConversation(conv.id);
    // 删除后重置聊天状态，防止指向已删除的对话
    notifier.newConversation();
    await _loadConversations();
  }

  @override
  Widget build(BuildContext context) {
    final charState = ref.watch(characterProvider);
    final theme = Theme.of(context);

    // 监听角色选中变化，当切换角色时自动重新加载对话列表
    ref.listen(characterProvider, (prev, next) {
      if (prev?.selectedCharacter?.id != next.selectedCharacter?.id) {
        _loadConversations();
      }
    });

    return Scaffold(
      appBar: AppBar(
        // 标题显示当前选中角色名称，未选中则显示应用名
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
          // 未选中角色时的引导提示
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('\u{1F4AC}', style: TextStyle(fontSize: 56)), // 💬
                  const SizedBox(height: 12),
                  const Text('请先在「联系人」Tab 选择角色',
                      style: TextStyle(color: Colors.grey, fontSize: 15)),
                ],
              ),
            )
          : _conversations.isEmpty
              // 无对话记录时的空状态
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text('\u{1F4ED}', style: TextStyle(fontSize: 48)), // 📭
                      const SizedBox(height: 12),
                      const Text('还没有对话',
                          style: TextStyle(color: Colors.grey, fontSize: 16)),
                      const SizedBox(height: 4),
                      const Text('点击右上角开始新对话',
                          style: TextStyle(color: Colors.grey, fontSize: 13)),
                    ],
                  ),
                )
              // 对话列表（支持下拉刷新）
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

  /// 构建单个对话卡片
  ///
  /// [conv] 对话对象。
  /// 卡片显示对话标题和相对时间，当前活跃的对话显示高亮边框。
  /// 点击卡片打开对话，点击删除按钮删除对话。
  Widget _buildConversationCard(ThemeData theme, Conversation conv) {
    // 判断是否为当前活跃对话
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
              // 删除按钮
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

  /// 格式化日期为相对时间字符串
  ///
  /// [dt] 要格式化的日期时间。
  ///
  /// 返回规则：
  /// - 小于 60 分钟 → "X分钟前"
  /// - 小于 24 小时 → "X小时前"
  /// - 否则 → "M/D HH:MM" 格式
  String _formatDate(DateTime dt) {
    final now = DateTime.now();
    final diff = now.difference(dt);
    if (diff.inMinutes < 60) return '${diff.inMinutes}分钟前';
    if (diff.inHours < 24) return '${diff.inHours}小时前';
    return '${dt.month}/${dt.day} ${dt.hour}:${dt.minute.toString().padLeft(2, '0')}';
  }
}
