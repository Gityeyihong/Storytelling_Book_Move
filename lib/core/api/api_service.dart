import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:huaben/core/logger/app_logger.dart';

class StreamResult {
  final String content;
  final String? reasoning;
  const StreamResult(this.content, {this.reasoning});
}

class ApiService {
  Dio _createDio() => Dio(BaseOptions(
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 180),
        sendTimeout: const Duration(seconds: 15),
        headers: {'Content-Type': 'application/json', 'Accept': 'text/event-stream'},
        validateStatus: (s) => s! < 500,
      ));

  final AppLogger _logger = AppLogger();

  Stream<StreamResult> sendMessageStream({
    required String endpoint,
    required String apiKey,
    required String model,
    required String prompt,
    required List<Map<String, String>> history,
  }) async* {
    // Validate inputs
    if (endpoint.isEmpty || apiKey.isEmpty) {
      _logger.error('Endpoint或API Key为空');
      yield StreamResult('[ERROR] Endpoint或API Key未配置');
      return;
    }

    final messages = <Map<String, String>>[
      {'role': 'system', 'content': prompt},
      ...history,
    ];

    final maskedKey = apiKey.length > 10 ? '${apiKey.substring(0, 8)}...${apiKey.substring(apiKey.length - 4)}' : '***';
    _logger.request('POST $endpoint model=$model key=$maskedKey');

    final dio = _createDio();
    Stream<List<int>>? bodyStream;
    int retries = 0;

    while (retries < 2) {
      try {
        final response = await dio.post(
          endpoint,
          data: jsonEncode({
            'model': model, 'messages': messages,
            'stream': true, 'max_tokens': 4096, 'temperature': 0.8,
          }),
          options: Options(
            headers: {'Authorization': 'Bearer $apiKey'},
            responseType: ResponseType.stream,
          ),
        );

        final code = response.statusCode ?? 0;

        if (code == 404) {
          _logger.error('404 → $endpoint');
          yield StreamResult('[ERROR] 404 Not Found\n$endpoint\n请检查Endpoint路径，应以 /chat/completions 结尾');
          return;
        }
        if (code == 401 || code == 403) {
          yield StreamResult('[ERROR] 认证失败($code)\n请检查API Key是否正确');
          return;
        }
        if (code == 429) {
          if (retries < 1) { retries++; await Future.delayed(const Duration(seconds: 2)); continue; }
          yield StreamResult('[ERROR] 请求过于频繁，请稍后重试');
          return;
        }
        if (code >= 400) {
          final body = await response.data.toString();
          _logger.error('HTTP $code: $body');
          yield StreamResult('[ERROR] HTTP $code\n${body.length > 200 ? body.substring(0, 200) : body}');
          return;
        }

        bodyStream = response.data.stream as Stream<List<int>>;
        _logger.info('连接成功 状态:$code');
        break; // Success - exit retry loop

      } on DioException catch (e) {
        final hint = endpoint.contains('openai.com') ? '\n提示: OpenAI在国内无法直连，请切换DeepSeek或通义千问预设' : '';
        if (e.type == DioExceptionType.connectionTimeout || e.type == DioExceptionType.connectionError) {
          if (retries < 1) { retries++; _logger.info('重试 $retries/1...'); await Future.delayed(const Duration(seconds: 1)); continue; }
          yield StreamResult('[ERROR] 无法连接到服务器\n$endpoint$hint');
          return;
        }
        yield StreamResult('[ERROR] 网络错误: ${e.message}$hint');
        return;
      } catch (e) {
        _logger.error('未知错误: $e');
        yield StreamResult('[ERROR] $e');
        return;
      }
    }

    if (bodyStream == null) return;

    // Process stream
    final contentBuf = StringBuffer();
    final reasonBuf = StringBuffer();
    bool found = false;
    int chars = 0;

    try {
      await for (final chunk in bodyStream) {
        for (final line in utf8.decode(chunk).split('\n')) {
          if (!line.startsWith('data: ')) continue;
          final data = line.substring(6).trim();
          if (data == '[DONE]') { _logger.response('流完成 ${chars}字'); return; }
          try {
            final j = jsonDecode(data);
            final delta = j['choices']?[0]?['delta'];
            if (delta == null) continue;

            final reason = delta['reasoning_content'] ?? delta['thinking'];
            if (reason is String && reason.isNotEmpty) {
              reasonBuf.write(reason);
              yield StreamResult('', reasoning: reason);
              continue;
            }

            final c = delta['content'];
            if (c is String && c.isNotEmpty) {
              chars += c.length;
              contentBuf.write(c);
              if (!found && contentBuf.toString().contains(']')) found = true;
              final p = parseEmotionTagLegacy(contentBuf.toString());
              yield StreamResult(p.content, reasoning: reasonBuf.isNotEmpty ? reasonBuf.toString() : null);
            }
          } catch (_) {}
        }
      }
      if (contentBuf.isNotEmpty) yield StreamResult(contentBuf.toString());
    } catch (e) {
      _logger.error('流中断: $e');
      if (contentBuf.isNotEmpty) yield StreamResult(contentBuf.toString());
    }
  }

  void dispose() {}
}

// Local copy to avoid import issues
class _EmotionResult { final String? tag; final String content; const _EmotionResult(this.tag, this.content); }
_EmotionResult parseEmotionTagLegacy(String text) {
  final re = RegExp(r'\[情绪:\s*([^\]]+)\]');
  final m = re.firstMatch(text);
  if (m == null) return _EmotionResult(null, text);
  return _EmotionResult(m.group(1)?.trim(), text.replaceRange(m.start, m.end, ''));
}
