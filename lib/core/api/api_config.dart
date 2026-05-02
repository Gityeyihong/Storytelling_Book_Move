import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class ModelPreset {
  final String name;
  final String modelId;
  final String description;
  final bool hasReasoning;

  const ModelPreset({
    required this.name,
    required this.modelId,
    required this.description,
    this.hasReasoning = false,
  });
}

class ProviderPreset {
  final String name;
  final String endpoint;
  final List<ModelPreset> models;
  final String emoji;

  const ProviderPreset({
    required this.name,
    required this.endpoint,
    required this.models,
    this.emoji = '🤖',
  });
}

const _providers = [
  ProviderPreset(
    name: 'DeepSeek',
    emoji: '🐋',
    endpoint: 'https://api.deepseek.com/v1/chat/completions',
    models: [
      ModelPreset(name: 'DeepSeek-V3', modelId: 'deepseek-chat', description: '通用对话，快速响应'),
      ModelPreset(name: 'DeepSeek-R1', modelId: 'deepseek-reasoner', description: '深度推理，思维链', hasReasoning: true),
    ],
  ),
  ProviderPreset(
    name: '通义千问',
    emoji: '☁️',
    endpoint: 'https://dashscope.aliyuncs.com/compatible-mode/v1/chat/completions',
    models: [
      ModelPreset(name: 'Qwen-Plus', modelId: 'qwen-plus', description: '均衡性能'),
      ModelPreset(name: 'Qwen-Max', modelId: 'qwen-max', description: '最强能力'),
      ModelPreset(name: 'Qwen-Turbo', modelId: 'qwen-turbo', description: '快速响应'),
      ModelPreset(name: 'Qwen-Thinking', modelId: 'qwq-plus', description: '深度思考模型', hasReasoning: true),
      ModelPreset(name: 'Qwen3-235B', modelId: 'qwen3-235b-a22b', description: '最新旗舰'),
      ModelPreset(name: 'Qwen3-32B', modelId: 'qwen3-32b', description: '性价比之选'),
    ],
  ),
  ProviderPreset(
    name: 'OpenAI',
    emoji: '🧠',
    endpoint: 'https://api.openai.com/v1/chat/completions',
    models: [
      ModelPreset(name: 'GPT-4o', modelId: 'gpt-4o', description: '旗舰多模态'),
      ModelPreset(name: 'GPT-4o-mini', modelId: 'gpt-4o-mini', description: '轻量快速'),
      ModelPreset(name: 'o1', modelId: 'o1', description: '推理模型', hasReasoning: true),
      ModelPreset(name: 'o3-mini', modelId: 'o3-mini', description: '轻量推理', hasReasoning: true),
    ],
  ),
];

List<ProviderPreset> get allProviders => _providers;

class ApiConfig {
  static const _storage = FlutterSecureStorage();

  static const _keyEndpoint = 'api_endpoint';
  static const _keyApiKey = 'api_key';
  static const _keyModel = 'api_model';
  static const _keyProvider = 'api_provider';

  static const defaultEndpoint = 'https://api.deepseek.com/v1/chat/completions';
  static const defaultModel = 'deepseek-chat';
  static const defaultProvider = 'DeepSeek';

  static String normalizeEndpoint(String url) {
    var c = url.trim();
    while (c.endsWith('/')) c = c.substring(0, c.length - 1);
    if (!c.endsWith('/chat/completions')) {
      if (c.endsWith('/v1')) {
        c = '$c/chat/completions';
      } else if (!c.contains('/chat/completions')) {
        c = '$c/v1/chat/completions';
      }
    }
    return c;
  }

  static Future<String> getEndpoint() async {
    final s = await _storage.read(key: _keyEndpoint);
    if (s == null || s.trim().isEmpty) return defaultEndpoint;
    final n = normalizeEndpoint(s);
    if (n != s.trim()) await _storage.write(key: _keyEndpoint, value: n);
    return n;
  }

  static Future<void> setEndpoint(String v) async {
    await _storage.write(key: _keyEndpoint, value: normalizeEndpoint(v));
  }

  static Future<String?> getApiKey() async => await _storage.read(key: _keyApiKey);
  static Future<void> setApiKey(String v) async => await _storage.write(key: _keyApiKey, value: v.trim());

  static Future<String> getModel() async =>
      await _storage.read(key: _keyModel) ?? defaultModel;
  static Future<void> setModel(String v) async =>
      await _storage.write(key: _keyModel, value: v.trim());

  static Future<String> getProvider() async =>
      await _storage.read(key: _keyProvider) ?? defaultProvider;
  static Future<void> setProvider(String v) async =>
      await _storage.write(key: _keyProvider, value: v);

  static Future<bool> isConfigured() async {
    final k = await getApiKey();
    return k != null && k.isNotEmpty;
  }

  static Future<void> applyProvider(ProviderPreset p) async {
    await _storage.write(key: _keyEndpoint, value: p.endpoint);
    await _storage.write(key: _keyProvider, value: p.name);
  }

  static Future<void> applyModel(String modelId) async {
    await _storage.write(key: _keyModel, value: modelId);
  }

  static List<String> get providerNames => _providers.map((p) => p.name).toList();
  static ProviderPreset? getProviderByName(String name) {
    try { return _providers.firstWhere((p) => p.name == name); } catch (_) { return null; }
  }

  static List<ModelPreset> getModelsForProvider(String providerName) {
    final p = getProviderByName(providerName);
    return p?.models ?? [];
  }
}
