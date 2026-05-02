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

enum ChatStatus { idle, sending, streaming, error }

class ChatMessage {
  final String content;
  final String role;
  final String? emotion;
  final String? reasoning;
  const ChatMessage({required this.content, required this.role, this.emotion, this.reasoning});
}

class ChatState {
  final int? currentConversationId;
  final List<ChatMessage> messages;
  final ChatStatus status;
  final String streamingContent;
  final String? streamingEmotion;
  final String streamingReasoning;
  final String? errorMessage;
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

  bool get isLoading => status == ChatStatus.sending || status == ChatStatus.streaming;
  bool get canSend => status == ChatStatus.idle || status == ChatStatus.error;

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

class ChatNotifier extends StateNotifier<ChatState> {
  final ApiService _api = ApiService();
  final PromptService _prompt = PromptService();
  final AppLogger _logger = AppLogger();
  final ChatRepository? _repo;
  final Ref _ref;
  StreamSubscription<dynamic>? _sub;

  ChatNotifier(this._repo, this._ref) : super(const ChatState());

  @override
  void dispose() {
    _sub?.cancel();
    _sub = null;
    super.dispose();
  }

  ChatRepository? get repo => _repo;

  // -- Conversation management --
  Future<int> createConversation(int characterId) async {
    if (_repo == null) return -1;
    try {
      final charState = _ref.read(characterProvider);
      final chars = charState.characters;
      if (chars.isEmpty) return -1;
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

  Future<void> loadConversation(int conversationId) async {
    if (_repo == null) return;
    if (state.currentConversationId == conversationId && state.messages.isNotEmpty) return;
    try {
      final messages = await _repo!.getMessages(conversationId);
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

  void newConversation() {
    _cancelSafe();
    state = state.copyWith(clearConversationId: true, messages: [], messageCount: 0);
  }

  // -- Sending --
  Future<void> sendMessage(String content, String characterPersonality,
      {List<WorldEntry> worldEntries = const []}) async {
    final text = content.trim();
    if (text.isEmpty) return;
    if (!state.canSend) return;

    // Validate API config
    final isConfigured = await ApiConfig.isConfigured();
    if (!isConfigured) {
      state = state.copyWith(errorMessage: '请先在「设置」中配置 API Key');
      return;
    }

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
    _saveMessageSafe(text, 'user');

    try {
      final endpoint = await ApiConfig.getEndpoint();
      final apiKey = await ApiConfig.getApiKey();
      final model = await ApiConfig.getModel();

      if (apiKey == null || apiKey.isEmpty) {
        state = state.copyWith(status: ChatStatus.error, errorMessage: '请先配置 API Key');
        return;
      }

      final history = state.messages.where((m) => m.role != 'system').map((m) {
        return {'role': m.role, 'content': m.content};
      }).toList();

      final prompt = _prompt.buildPrompt(
        characterPersonality: characterPersonality,
        worldEntries: worldEntries,
        highlights: null,
        userMessage: text,
      );

      final stream = _api.sendMessageStream(
        endpoint: endpoint,
        apiKey: apiKey,
        model: model,
        prompt: prompt,
        history: history,
      );

      state = state.copyWith(status: ChatStatus.streaming);
      final contentBuffer = StringBuffer();
      final reasoningBuffer = StringBuffer();
      bool foundEmotion = false;

      _cancelSafe();
      _sub = stream.listen(
        (result) {
          final r = result as StreamResult;
          if (r.content.startsWith('[ERROR]')) {
            state = state.copyWith(status: ChatStatus.error, errorMessage: r.content.substring(8));
            return;
          }
          if (r.reasoning != null) {
            reasoningBuffer.write(r.reasoning);
            state = state.copyWith(streamingReasoning: reasoningBuffer.toString());
          }
          if (r.content.isNotEmpty) {
            contentBuffer.write(r.content);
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

  void _saveMessageSafe(String content, String role) {
    if (_repo == null || state.currentConversationId == null) return;
    _repo!.saveMessage(
      conversationId: state.currentConversationId!,
      role: role,
      content: content,
    ).catchError((e) => _logger.error('保存消息失败: $e'));
  }

  void stopStream() {
    _cancelSafe();
    if (state.isLoading && state.streamingContent.isNotEmpty) {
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

  void clearError() => state = state.copyWith(clearError: true);

  void _cancelSafe() {
    _sub?.cancel();
    _sub = null;
  }
}

final chatRepositoryProvider = Provider<ChatRepository?>((ref) {
  throw UnimplementedError('Must be overridden');
});

final chatProvider = StateNotifierProvider<ChatNotifier, ChatState>((ref) {
  final repo = ref.watch(chatRepositoryProvider);
  return ChatNotifier(repo, ref);
});
