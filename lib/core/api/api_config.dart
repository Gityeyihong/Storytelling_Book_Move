import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class ApiConfig {
  static const _storage = FlutterSecureStorage();

  static const _keyEndpoint = 'api_endpoint';
  static const _keyApiKey = 'api_key';
  static const _keyModel = 'api_model';

  static const defaultEndpoint = 'https://api.deepseek.com/v1/chat/completions';
  static const defaultModel = 'deepseek-chat';

  static const _presets = {
    'DeepSeek': {
      'endpoint': 'https://api.deepseek.com/v1/chat/completions',
      'model': 'deepseek-chat',
    },
    '通义千问 (Qwen)': {
      'endpoint':
          'https://dashscope.aliyuncs.com/compatible-mode/v1/chat/completions',
      'model': 'qwen-plus',
    },
    'OpenAI 兼容': {
      'endpoint': 'https://api.openai.com/v1/chat/completions',
      'model': 'gpt-4o-mini',
    },
  };

  static List<String> get presetNames => _presets.keys.toList();
  static Map<String, String>? getPreset(String name) => _presets[name];

  static String normalizeEndpoint(String url) {
    var cleaned = url.trim();
    // Remove trailing slash
    while (cleaned.endsWith('/')) {
      cleaned = cleaned.substring(0, cleaned.length - 1);
    }
    // Auto-append /chat/completions if missing
    if (!cleaned.endsWith('/chat/completions')) {
      if (cleaned.endsWith('/v1')) {
        cleaned = '$cleaned/chat/completions';
      } else if (!cleaned.contains('/chat/completions')) {
        cleaned = '$cleaned/v1/chat/completions';
      }
    }
    return cleaned;
  }

  static Future<String> getEndpoint() async {
    final saved = await _storage.read(key: _keyEndpoint);
    if (saved == null || saved.trim().isEmpty) return defaultEndpoint;

    final normalized = normalizeEndpoint(saved);
    // Auto-fix stored value if needed
    if (normalized != saved.trim()) {
      await _storage.write(key: _keyEndpoint, value: normalized);
    }
    return normalized;
  }

  static Future<void> setEndpoint(String value) async {
    await _storage.write(
        key: _keyEndpoint, value: normalizeEndpoint(value));
  }

  static Future<String?> getApiKey() async {
    return await _storage.read(key: _keyApiKey);
  }

  static Future<void> setApiKey(String value) async {
    await _storage.write(key: _keyApiKey, value: value.trim());
  }

  static Future<String> getModel() async {
    return await _storage.read(key: _keyModel) ?? defaultModel;
  }

  static Future<void> setModel(String value) async {
    await _storage.write(key: _keyModel, value: value.trim());
  }

  static Future<bool> isConfigured() async {
    final key = await getApiKey();
    return key != null && key.isNotEmpty;
  }

  static Future<void> applyPreset(String name) async {
    final preset = _presets[name];
    if (preset != null) {
      await _storage.write(
          key: _keyEndpoint, value: preset['endpoint']!);
      await _storage.write(key: _keyModel, value: preset['model']!);
    }
  }
}
