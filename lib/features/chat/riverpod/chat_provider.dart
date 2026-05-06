/// 聊天状态管理与流式消息处理的核心文件。
///
/// 本文件定义了聊天功能的状态机（ChatState）和状态管理逻辑（ChatNotifier）。
/// 核心职责包括：
/// - 管理聊天状态枚举（idle、sending、streaming、error）
/// - 通过 Riverpod 的 StateNotifier 驱动 UI 层重建
/// - 处理流式 API 响应的逐字接收与解析
/// - 管理会话的创建、加载、发送消息等生命周期操作
/// - 解析消息中的情绪标签（如 [情绪: 开心]）
library;

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:huaben/core/api/api_config.dart';
import 'package:huaben/core/api/api_service.dart';
import 'package:huaben/core/database/database.dart';
import 'package:huaben/core/logger/app_logger.dart';
import 'package:huaben/core/prompt/prompt_service.dart';
import 'package:huaben/core/utils.dart';
import 'package:huaben/features/chat/data/chat_repository.dart';
import 'package:huaben/features/characters/riverpod/character_provider.dart';

/// 聊天状态枚举，表示当前聊天的整体状态。
///
/// - [ChatStatus.idle]：空闲状态，可以发送新消息
/// - [ChatStatus.sending]：正在发送消息（API 请求已发起，尚未收到流式响应）
/// - [ChatStatus.streaming]：正在接收流式响应（逐字返回中）
/// - [ChatStatus.error]：发生错误，需要用户处理
enum ChatStatus { idle, sending, streaming, error }

/// 聊天消息数据模型。
///
/// 表示单条聊天消息，包含消息内容、角色、情绪标签和推理过程。
/// 使用 const 构造函数以支持不可变数据结构。
class ChatMessage {
  /// 消息文本内容（已去除情绪标签的纯文本）
  final String content;

  /// 消息发送者角色，'user' 或 'assistant'
  final String role;

  /// 消息关联的情绪标签，如 '开心'、'悲伤'、'平静' 等
  final String? emotion;

  /// AI 模型的推理/思考过程文本
  final String? reasoning;

  const ChatMessage({required this.content, required this.role, this.emotion, this.reasoning});
}

/// 聊天状态数据类，封装了聊天界面的全部状态。
///
/// 设计为不可变类型，通过 [copyWith] 方法创建新实例以触发 UI 重建。
/// 包含当前会话 ID、消息列表、流式状态、错误信息等字段。
class ChatState {
  /// 当前活动会话的数据库 ID，为 null 表示尚未创建或选择会话
  final int? currentConversationId;

  /// 已确认的消息列表（不含正在流式接收的临时内容）
  final List<ChatMessage> messages;

  /// 当前聊天状态机状态
  final ChatStatus status;

  /// 流式接收过程中累积的临时文本内容
  final String streamingContent;

  /// 流式接收过程中解析出的情绪标签
  final String? streamingEmotion;

  /// 流式接收过程中累积的推理内容
  final String streamingReasoning;

  /// 错误消息文本，为 null 表示无错误
  final String? errorMessage;

  /// 消息总数，用于跟踪和视图控制
  final int messageCount;

  const ChatState({
    this.currentConversationId,
    this.messages = const [],
    this.status = ChatStatus.idle,
    this.streamingContent = '',
    this.streamingEmotion,
    this.streamingReasoning = '',
    this.errorMessage,
    this.messageCount = 0,
  });

  /// 是否处于加载状态（发送中或流式接收中）
  bool get isLoading => status == ChatStatus.sending || status == ChatStatus.streaming;

  /// 是否可以发送新消息（空闲状态或错误状态下）
  bool get canSend => status == ChatStatus.idle || status == ChatStatus.error;

  /// 创建状态副本，可选地覆盖指定字段。
  ///
  /// [currentConversationId]：新的会话 ID
  /// [clearConversationId]：若为 true，则将会话 ID 置为 null
  /// [messages]：新的消息列表
  /// [status]：新的聊天状态
  /// [streamingContent]：新的流式内容
  /// [streamingEmotion]：新的流式情绪标签
  /// [streamingReasoning]：新的流式推理内容
  /// [errorMessage]：新的错误消息
  /// [clearError]：若为 true，则清除错误消息
  /// [messageCount]：新的消息计数
  ChatState copyWith({
    int? currentConversationId,
    bool clearConversationId = false,
    List<ChatMessage>? messages,
    ChatStatus? status,
    String? streamingContent,
    String? streamingEmotion,
    String? streamingReasoning,
    String? errorMessage,
    bool clearError = false,
    int? messageCount,
  }) {
    return ChatState(
      currentConversationId:
          clearConversationId ? null : (currentConversationId ?? this.currentConversationId),
      messages: messages ?? this.messages,
      status: status ?? this.status,
      streamingContent: streamingContent ?? this.streamingContent,
      streamingEmotion: streamingEmotion ?? this.streamingEmotion,
      streamingReasoning: streamingReasoning ?? this.streamingReasoning,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      messageCount: messageCount ?? this.messageCount,
    );
  }
}

/// 聊天功能的核心状态管理类，继承自 StateNotifier。
///
/// 负责协调 API 调用、流式响应处理、会话管理、消息持久化等核心业务逻辑。
/// 通过 Riverpod 注入到 UI 层，实现状态驱动的单向数据流架构。
///
/// 设计决策：
/// - 使用 StateNotifier 而非 ChangeNotifier，以获得更好的不可变状态管理和 Riverpod 集成
/// - 流式响应通过 StreamSubscription 管理，支持取消操作
/// - 消息保存采用 fire-and-forget 模式，不阻塞 UI 更新
class ChatNotifier extends StateNotifier<ChatState> {
  /// API 服务实例，负责发送请求和处理流式响应
  final ApiService _api = ApiService();

  /// Prompt 构建服务，负责组装系统提示词
  final PromptService _prompt = PromptService();

  /// 日志服务实例
  final AppLogger _logger = AppLogger();

  /// 数据库仓库实例，为 null 时表示持久化不可用（如未初始化数据库）
  final ChatRepository? _repo;

  /// Riverpod Ref 引用，用于读取其他 Provider 的状态
  final Ref _ref;

  /// 当前流式响应的订阅对象，用于取消流式接收
  StreamSubscription<dynamic>? _sub;

  /// 构造函数。
  ///
  /// [_repo]：聊天数据库仓库，可为 null
  /// [_ref]：Riverpod 引用，用于跨 Provider 读取状态
  ChatNotifier(this._repo, this._ref) : super(const ChatState());

  /// 销毁时取消流式订阅并释放资源
  @override
  void dispose() {
    _sub?.cancel();
    _sub = null;
    super.dispose();
  }

  /// 获取关联的数据库仓库实例
  ChatRepository? get repo => _repo;

  // -- Conversation management --
  // -- 会话管理区 --

  /// 为新对话创建一个数据库会话记录。
  ///
  /// [characterId]：关联的角色 ID
  /// 返回：新创建的会话 ID，失败时返回 -1
  ///
  /// 流程：
  /// 1. 从 characterProvider 读取角色信息获取角色名
  /// 2. 调用仓库创建会话，标题格式为 "与{角色名}的对话"
  /// 3. 将当前状态中的会话 ID 更新为新创建的 ID
  Future<int> createConversation(int characterId) async {
    if (_repo == null) return -1;
    try {
      final charState = _ref.read(characterProvider);
      final chars = charState.characters;
      if (chars.isEmpty) return -1;
      // 从角色列表中匹配对应 ID 的角色
      final char = chars.firstWhere((c) => c.id == characterId);
      final id = await _repo!.createConversation(characterId, title: '与${char.name}的对话');
      state = state.copyWith(currentConversationId: id);
      _logger.info('创建对话 id=$id');
      return id;
    } catch (e) {
      _logger.error('创建对话失败: $e');
      return -1;
    }
  }

  /// 从数据库加载指定会话的消息历史。
  ///
  /// [conversationId]：要加载的会话 ID
  ///
  /// 加载时会将数据库中的消息转换为 ChatMessage 对象，
  /// 并解析其中的情绪标签。如果当前状态已经加载了相同会话且消息不为空，
  /// 则跳过加载以避免重复请求。
  Future<void> loadConversation(int conversationId) async {
    if (_repo == null) return;
    // 避免重复加载相同会话
    if (state.currentConversationId == conversationId && state.messages.isNotEmpty) return;
    try {
      final messages = await _repo!.getMessages(conversationId);
      // 将数据库消息转换为视图层 ChatMessage，同时解析情绪标签
      final chatMessages = messages.map((m) {
        final parsed = parseEmotionTag(m.content);
        return ChatMessage(content: parsed.content, role: m.role, emotion: parsed.tag);
      }).toList();
      state = state.copyWith(
        currentConversationId: conversationId,
        messages: chatMessages,
        messageCount: messages.length,
      );
    } catch (e) {
      _logger.error('加载对话失败: $e');
      state = state.copyWith(errorMessage: '加载对话失败');
    }
  }

  /// 新建空白对话，清空当前消息列表和会话引用。
  ///
  /// 该方法会安全取消流式订阅并重置所有状态。
  void newConversation() {
    _cancelSafe();
    state = state.copyWith(clearConversationId: true, messages: [], messageCount: 0);
  }

  // -- Sending --
  // -- 消息发送区 --

  /// 发送用户消息并启动流式对话。
  ///
  /// [content]：用户输入的原始文本
  /// [characterPersonality]：角色人设描述，用于构建系统提示词
  /// [worldEntries]：当前生效的世界条目列表，用于构建上下文
  ///
  /// 核心流程：
  /// 1. 验证输入和 API 配置
  /// 2. 将用户消息添加到状态中
  /// 3. 构建系统提示词和对话历史
  /// 4. 发起流式 API 请求
  /// 5. 逐字接收响应并更新 streamingContent
  /// 6. 流结束后将完整消息添加到消息列表
  Future<void> sendMessage(String content, String characterPersonality,
      {List<WorldEntry> worldEntries = const []}) async {
    final text = content.trim();
    if (text.isEmpty) return;
    if (!state.canSend) return;

    // Validate API config
    // 验证 API 配置是否完整
    final isConfigured = await ApiConfig.isConfigured();
    if (!isConfigured) {
      state = state.copyWith(errorMessage: '请先在「设置」中配置 API Key');
      return;
    }

    // 构造用户消息并更新状态为发送中
    final userMsg = ChatMessage(content: text, role: 'user');
    state = state.copyWith(
      messages: [...state.messages, userMsg],
      status: ChatStatus.sending,
      streamingContent: '',
      streamingEmotion: null,
      streamingReasoning: '',
      messageCount: state.messageCount + 1,
    );

    // Save user message (non-critical)
    // 保存用户消息到数据库（非关键操作，允许异步失败）
    _saveMessageSafe(text, 'user');

    try {
      final endpoint = await ApiConfig.getEndpoint();
      final apiKey = await ApiConfig.getApiKey();
      final model = await ApiConfig.getModel();

      if (apiKey == null || apiKey.isEmpty) {
        state = state.copyWith(status: ChatStatus.error, errorMessage: '请先配置 API Key');
        return;
      }

      // 构建对话历史，过滤掉 system 角色消息
      final history = state.messages.where((m) => m.role != 'system').map((m) {
        return {'role': m.role, 'content': m.content};
      }).toList();

      // 构建完整系统提示词（角色人设 + 世界条目 + 用户消息）
      final prompt = _prompt.buildPrompt(
        characterPersonality: characterPersonality,
        worldEntries: worldEntries,
        highlights: null,
        userMessage: text,
      );

      // 发起流式 API 请求
      final stream = _api.sendMessageStream(
        endpoint: endpoint,
        apiKey: apiKey,
        model: model,
        prompt: prompt,
        history: history,
      );

      state = state.copyWith(status: ChatStatus.streaming);

      // 字符缓冲区：积累流式响应中的文本片段
      final contentBuffer = StringBuffer();
      // 推理缓冲区：积累推理/思考过程的文本
      final reasoningBuffer = StringBuffer();
      // 标记是否已在内容中检测到情绪标签的闭合符 ']'
      bool foundEmotion = false;

      _cancelSafe();
      _sub = stream.listen(
        (result) {
          final r = result as StreamResult;
          // 检测错误响应
          if (r.content.startsWith('[ERROR]')) {
            state = state.copyWith(status: ChatStatus.error, errorMessage: r.content.substring(8));
            return;
          }
          // 积累推理内容
          if (r.reasoning != null) {
            reasoningBuffer.write(r.reasoning);
            state = state.copyWith(streamingReasoning: reasoningBuffer.toString());
          }
          // 积累文本内容并实时解析情绪标签
          if (r.content.isNotEmpty) {
            contentBuffer.write(r.content);
            // 查找情绪标签的闭合标记 ']'，检测到后标记为已找到
            if (!foundEmotion && contentBuffer.toString().contains(']')) {
              foundEmotion = true;
            }
            final parsed = parseEmotionTag(contentBuffer.toString());
            state = state.copyWith(
              streamingContent: parsed.content,
              streamingEmotion: parsed.tag,
            );
          }
        },
        onDone: () {
          // 流式接收完成：解析最终情绪标签并保存完整助手消息
          if (!mounted) return;
          final fullContent = contentBuffer.toString();
          final parsed = parseEmotionTag(fullContent);
          state = state.copyWith(
            messages: [...state.messages, ChatMessage(
              content: parsed.content, role: 'assistant',
              emotion: parsed.tag,
              reasoning: reasoningBuffer.isNotEmpty ? reasoningBuffer.toString() : null,
            )],
            status: ChatStatus.idle,
            streamingContent: '',
            streamingEmotion: null,
            streamingReasoning: '',
            messageCount: state.messageCount + 1,
          );
          _saveMessageSafe(fullContent, 'assistant');
        },
        onError: (e) {
          // 流式接收出错时设置错误状态
          if (!mounted) return;
          state = state.copyWith(status: ChatStatus.error, errorMessage: '连接错误');
          _logger.error('流错误: $e');
        },
        cancelOnError: true,
      );
    } catch (e) {
      state = state.copyWith(status: ChatStatus.error, errorMessage: '发送失败: $e');
      _logger.error('发送异常: $e');
    }
  }

  /// 安全保存消息到数据库（fire-and-forget 模式）。
  ///
  /// [content]：消息内容
  /// [role]：消息角色（'user' 或 'assistant'）
  ///
  /// 该方法不会阻塞 UI 更新，失败时仅记录日志。
  void _saveMessageSafe(String content, String role) {
    if (_repo == null || state.currentConversationId == null) return;
    _repo!.saveMessage(
      conversationId: state.currentConversationId!,
      role: role,
      content: content,
    ).catchError((e) => _logger.error('保存消息失败: $e'));
  }

  /// 停止当前流式接收，并将已接收的部分内容保存为助手消息。
  ///
  /// 取消流订阅后，将缓冲区内容包裹默认情绪标签 [情绪: 平静] 后作为最终消息。
  /// 如果尚未收到任何文本内容，则仅重置状态为空闲。
  void stopStream() {
    _cancelSafe();
    if (state.isLoading && state.streamingContent.isNotEmpty) {
      // 将已接收的部分内容包装默认情绪标签后保存
      final full = '[情绪: 平静]${state.streamingContent}';
      final parsed = parseEmotionTag(full);
      state = state.copyWith(
        messages: [...state.messages, ChatMessage(content: parsed.content, role: 'assistant', emotion: parsed.tag)],
        status: ChatStatus.idle,
        streamingContent: '',
        streamingEmotion: null,
        streamingReasoning: '',
      );
      _saveMessageSafe(full, 'assistant');
    } else {
      state = state.copyWith(status: ChatStatus.idle);
    }
  }

  /// 清除错误消息状态
  void clearError() => state = state.copyWith(clearError: true);

  /// 安全取消当前流式订阅，忽略 null 情况。
  void _cancelSafe() {
    _sub?.cancel();
    _sub = null;
  }
}

/// Riverpod Provider，提供 ChatRepository 实例。
///
/// 该 Provider 抛出 UnimplementedError 作为默认值，
/// 实际实现需要在应用初始化时通过 overrideWithValue 重写。
final chatRepositoryProvider = Provider<ChatRepository?>((ref) {
  throw UnimplementedError('Must be overridden');
});

/// Riverpod StateNotifierProvider，提供 ChatNotifier 和 ChatState。
///
/// 依赖 [chatRepositoryProvider] 获取数据库仓库实例，
/// 创建 ChatNotifier 作为聊天功能的核心状态管理器。
final chatProvider = StateNotifierProvider<ChatNotifier, ChatState>((ref) {
  final repo = ref.watch(chatRepositoryProvider);
  return ChatNotifier(repo, ref);
});
