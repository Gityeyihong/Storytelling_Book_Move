/// API 服务文件（api_service.dart）
/// 封装了基于 Dio 的 SSE（Server-Sent Events）流式请求服务。
/// 负责构建请求、发送消息、解析流式响应，并处理重试、错误和情绪标签提取。
/// 支持 reasoning_content 和 thinking 字段的推理内容流式返回。

import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:huaben/core/logger/app_logger.dart';

/// 流式结果数据类
/// 封装每次从 SSE 流中解析出的内容片段。
class StreamResult {
  /// 普通文本内容片段
  final String content;
  /// 推理/思考内容片段（可选，用于显示思维链）
  final String? reasoning;
  const StreamResult(this.content, {this.reasoning});
}

/// API 服务类
/// 封装与 LLM API 的通信逻辑，支持流式响应和自动重试。
/// 使用单例 Dio 实例模式，通过 sendMessageStream 返回异步生成器流。
class ApiService {
  /// 创建 Dio 实例的内部工厂方法
  /// 每次调用都会创建新的 Dio 实例，配置连接超时、接收超时等参数。
  Dio _createDio() => Dio(BaseOptions(
        // 连接超时 15 秒
        connectTimeout: const Duration(seconds: 15),
        // 接收超时 180 秒（允许长文本生成）
        receiveTimeout: const Duration(seconds: 180),
        // 发送超时 15 秒
        sendTimeout: const Duration(seconds: 15),
        // 请求头：JSON 格式，接受 SSE 流
        headers: {'Content-Type': 'application/json', 'Accept': 'text/event-stream'},
        // 不将 4xx 状态码视为错误，在代码中手动处理
        validateStatus: (s) => s! < 500,
      ));

  // 日志记录器实例
  final AppLogger _logger = AppLogger();

  /// 发送消息并返回 SSE 流
  /// 使用 async* 生成器，逐步 yield StreamResult 给调用者。
  /// [endpoint] API 终端地址
  /// [apiKey] API 密钥
  /// [model] 模型标识符
  /// [prompt] 系统提示词
  /// [history] 历史消息列表，每项包含 role 和 content
  Stream<StreamResult> sendMessageStream({
    required String endpoint,
    required String apiKey,
    required String model,
    required String prompt,
    required List<Map<String, String>> history,
  }) async* {
    // 校验必填参数：终端地址和 API Key 不能为空
    if (endpoint.isEmpty || apiKey.isEmpty) {
      _logger.error('Endpoint或API Key为空');
      yield StreamResult('[ERROR] Endpoint或API Key未配置');
      return;
    }

    // 构建消息列表：system 消息 + 历史对话
    final messages = <Map<String, String>>[
      {'role': 'system', 'content': prompt},
      ...history,
    ];

    // 脱敏处理 API Key，只显示前 8 位和后 4 位用于日志
    final maskedKey = apiKey.length > 10 ? '${apiKey.substring(0, 8)}...${apiKey.substring(apiKey.length - 4)}' : '***';
    _logger.request('POST $endpoint model=$model key=$maskedKey');

    final dio = _createDio();
    // SSE 流主体，在成功连接后被赋值
    Stream<List<int>>? bodyStream;
    // 重试计数器，最多重试 1 次（总共 2 次尝试）
    int retries = 0;

    // 请求重试循环
    while (retries < 2) {
      try {
        // 发起 POST 请求，body 为 JSON 格式
        final response = await dio.post(
          endpoint,
          data: jsonEncode({
            'model': model, 'messages': messages,
            // stream=true 启用 SSE 流式响应
            'stream': true, 'max_tokens': 4096, 'temperature': 0.8,
          }),
          options: Options(
            headers: {'Authorization': 'Bearer $apiKey'},
            // 响应类型设为流式，以便逐块读取
            responseType: ResponseType.stream,
          ),
        );

        final code = response.statusCode ?? 0;

        // 根据 HTTP 状态码进行分类处理

        // 404：终端地址不存在，提示检查路径
        if (code == 404) {
          _logger.error('404 → $endpoint');
          yield StreamResult('[ERROR] 404 Not Found\n$endpoint\n请检查Endpoint路径，应以 /chat/completions 结尾');
          return;
        }
        // 401/403：认证失败，检查 API Key
        if (code == 401 || code == 403) {
          yield StreamResult('[ERROR] 认证失败($code)\n请检查API Key是否正确');
          return;
        }
        // 429：请求频率限制，重试一次
        if (code == 429) {
          if (retries < 1) { retries++; await Future.delayed(const Duration(seconds: 2)); continue; }
          yield StreamResult('[ERROR] 请求过于频繁，请稍后重试');
          return;
        }
        // 其他 4xx 错误：返回错误详情（截断长文本）
        if (code >= 400) {
          final body = await response.data.toString();
          _logger.error('HTTP $code: $body');
          yield StreamResult('[ERROR] HTTP $code\n${body.length > 200 ? body.substring(0, 200) : body}');
          return;
        }

        // 连接成功，获取流主体并跳出重试循环
        bodyStream = response.data.stream as Stream<List<int>>;
        _logger.info('连接成功 状态:$code');
        break;

      } on DioException catch (e) {
        // 网络层面异常处理
        final hint = endpoint.contains('openai.com') ? '\n提示: OpenAI在国内无法直连，请切换DeepSeek或通义千问预设' : '';
        // 连接超时或无法连接，重试一次
        if (e.type == DioExceptionType.connectionTimeout || e.type == DioExceptionType.connectionError) {
          if (retries < 1) { retries++; _logger.info('重试 $retries/1...'); await Future.delayed(const Duration(seconds: 1)); continue; }
          yield StreamResult('[ERROR] 无法连接到服务器\n$endpoint$hint');
          return;
        }
        // 其他 Dio 错误
        yield StreamResult('[ERROR] 网络错误: ${e.message}$hint');
        return;
      } catch (e) {
        // 未知异常
        _logger.error('未知错误: $e');
        yield StreamResult('[ERROR] $e');
        return;
      }
    }

    // 如果流主体仍为空，说明连接失败，直接返回
    if (bodyStream == null) return;

    // 开始处理 SSE 流数据
    final contentBuf = StringBuffer();   // 累积普通文本内容
    final reasonBuf = StringBuffer();    // 累积推理/思考内容
    bool found = false;                  // 是否已找到情绪标签结束符 ']'
    int chars = 0;                       // 已接收字符数统计

    try {
      // 逐块读取流数据
      await for (final chunk in bodyStream) {
        // 解码 UTF-8 并按行分割
        for (final line in utf8.decode(chunk).split('\n')) {
          // 标准 SSE 格式以 "data: " 开头
          if (!line.startsWith('data: ')) continue;
          final data = line.substring(6).trim();
          // [DONE] 标记表示流结束
          if (data == '[DONE]') { _logger.response('流完成 ${chars}字'); return; }
          try {
            final j = jsonDecode(data);
            final delta = j['choices']?[0]?['delta'];
            if (delta == null) continue;

            // 提取推理/思考内容（支持 reasoning_content 和 thinking 两种字段名）
            final reason = delta['reasoning_content'] ?? delta['thinking'];
            if (reason is String && reason.isNotEmpty) {
              reasonBuf.write(reason);
              // 单独 yield 推理内容
              yield StreamResult('', reasoning: reason);
              continue;
            }

            // 提取普通文本内容
            final c = delta['content'];
            if (c is String && c.isNotEmpty) {
              chars += c.length;
              contentBuf.write(c);
              // 检测情绪标签是否已完成（找到 ']' 字符）
              if (!found && contentBuf.toString().contains(']')) found = true;
              // 解析情绪标签并返回纯净文本内容
              final p = parseEmotionTagLegacy(contentBuf.toString());
              yield StreamResult(p.content, reasoning: reasonBuf.isNotEmpty ? reasonBuf.toString() : null);
            }
          } catch (_) {
            // 忽略单条数据解析异常，继续处理下一条
          }
        }
      }
      // 流正常结束后，yield 最终累积的完整内容
      if (contentBuf.isNotEmpty) yield StreamResult(contentBuf.toString());
    } catch (e) {
      // 流读取中断时，仍返回已累积的内容
      _logger.error('流中断: $e');
      if (contentBuf.isNotEmpty) yield StreamResult(contentBuf.toString());
    }
  }

  /// 释放资源（预留接口，当前无实际操作）
  void dispose() {}
}

/// 情绪标签解析的临时结果类（本地定义，避免导入问题）
class _EmotionResult { final String? tag; final String content; const _EmotionResult(this.tag, this.content); }

/// 从文本中解析情绪标签 [情绪: xxx]
/// 使用正则表达式匹配 [情绪: xxx] 格式，提取标签并移除原文中的标签文本。
/// [text] 包含可能情绪标签的原始文本
/// 返回 _EmotionResult，包含解析出的标签和去除标签后的内容
_EmotionResult parseEmotionTagLegacy(String text) {
  // 正则匹配 [情绪: 任意内容]
  final re = RegExp(r'\[情绪:\s*([^\]]+)\]');
  final m = re.firstMatch(text);
  if (m == null) return _EmotionResult(null, text);
  // group(1) 为标签内容（去除首尾空白），同时从原文中移除整个标签
  return _EmotionResult(m.group(1)?.trim(), text.replaceRange(m.start, m.end, ''));
}
