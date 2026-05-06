/// API 配置文件（api_config.dart）
/// 定义 LLM 服务提供商预设和模型预设的数据模型，
/// 以及 ApiConfig 类用于持久化存储和读取用户的 API 配置。
/// 配置项（终端地址、API Key、模型名称、提供商）通过 FlutterSecureStorage 加密存储。

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// 模型预设数据类
/// 表示某个提供商下的一个具体模型，包含名称、ID、描述等信息。
class ModelPreset {
  /// 模型显示名称，如 "DeepSeek-V3"
  final String name;
  /// 模型 ID，发送给 API 时使用的标识符，如 "deepseek-chat"
  final String modelId;
  /// 模型描述文字，展示给用户
  final String description;
  /// 是否支持深度推理/思维链功能
  final bool hasReasoning;

  const ModelPreset({
    required this.name,
    required this.modelId,
    required this.description,
    this.hasReasoning = false,
  });
}

/// 服务提供商预设数据类
/// 表示一个 LLM 服务提供商，包含名称、API 终端地址、支持的模型列表等。
class ProviderPreset {
  /// 提供商显示名称，如 "DeepSeek"
  final String name;
  /// API 终端地址 URL
  final String endpoint;
  /// 该提供商支持的模型列表
  final List<ModelPreset> models;
  /// 提供商对应的 Emoji 图标
  final String emoji;

  const ProviderPreset({
    required this.name,
    required this.endpoint,
    required this.models,
    this.emoji = '🤖',
  });
}

/// 内置的服务提供商预设列表（私有常量）
/// 包含 DeepSeek、通义千问、OpenAI 三个提供商的预设配置。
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

/// 获取所有内置提供商列表的 getter
List<ProviderPreset> get allProviders => _providers;

/// API 配置管理类
/// 使用 FlutterSecureStorage 安全地持久化 API 配置信息。
/// 提供终端地址标准化、配置读写、提供商/模型切换等功能。
class ApiConfig {
  // 安全存储实例，使用静态常量避免重复创建
  static const _storage = FlutterSecureStorage();

  // 存储键名常量
  static const _keyEndpoint = 'api_endpoint';
  static const _keyApiKey = 'api_key';
  static const _keyModel = 'api_model';
  static const _keyProvider = 'api_provider';

  // 默认配置值
  static const defaultEndpoint = 'https://api.deepseek.com/v1/chat/completions';
  static const defaultModel = 'deepseek-chat';
  static const defaultProvider = 'DeepSeek';

  /// 标准化终端地址
  /// 去除首尾空白和尾部斜杠，确保 URL 以 /chat/completions 结尾。
  /// 如果 URL 以 /v1 结尾，自动追加 /chat/completions。
  /// 如果 URL 不包含 /chat/completions，自动追加 /v1/chat/completions。
  /// [url] 用户输入的原始 URL
  /// 返回标准化后的 URL 字符串
  static String normalizeEndpoint(String url) {
    var c = url.trim();
    // 去除尾部所有连续斜杠
    while (c.endsWith('/')) c = c.substring(0, c.length - 1);
    if (!c.endsWith('/chat/completions')) {
      if (c.endsWith('/v1')) {
        // 如果以 /v1 结尾，追加 /chat/completions
        c = '$c/chat/completions';
      } else if (!c.contains('/chat/completions')) {
        // 如果不包含 /chat/completions，追加 /v1/chat/completions
        c = '$c/v1/chat/completions';
      }
    }
    return c;
  }

  /// 获取终端地址
  /// 从安全存储中读取，如果不存在或为空则返回默认值。
  /// 读取时会自动标准化并回写存储。
  static Future<String> getEndpoint() async {
    final s = await _storage.read(key: _keyEndpoint);
    if (s == null || s.trim().isEmpty) return defaultEndpoint;
    final n = normalizeEndpoint(s);
    // 如果标准化后的值与原始值不同，回写存储
    if (n != s.trim()) await _storage.write(key: _keyEndpoint, value: n);
    return n;
  }

  /// 设置终端地址（自动标准化后存储）
  /// [v] 用户输入的终端地址
  static Future<void> setEndpoint(String v) async {
    await _storage.write(key: _keyEndpoint, value: normalizeEndpoint(v));
  }

  /// 获取 API Key
  /// 返回存储的 API Key，可能为 null
  static Future<String?> getApiKey() async => await _storage.read(key: _keyApiKey);
  /// 设置 API Key（自动去除首尾空白）
  /// [v] 用户输入的 API Key
  static Future<void> setApiKey(String v) async => await _storage.write(key: _keyApiKey, value: v.trim());

  /// 获取当前选择的模型 ID
  /// 如果存储中没有则返回默认模型
  static Future<String> getModel() async =>
      await _storage.read(key: _keyModel) ?? defaultModel;
  /// 设置模型 ID
  /// [v] 模型标识符字符串
  static Future<void> setModel(String v) async =>
      await _storage.write(key: _keyModel, value: v.trim());

  /// 获取当前选择的提供商名称
  /// 如果存储中没有则返回默认提供商
  static Future<String> getProvider() async =>
      await _storage.read(key: _keyProvider) ?? defaultProvider;
  /// 设置提供商名称
  /// [v] 提供商名称
  static Future<void> setProvider(String v) async =>
      await _storage.write(key: _keyProvider, value: v);

  /// 检查 API 是否已配置
  /// 判断 API Key 是否已填写且非空
  static Future<bool> isConfigured() async {
    final k = await getApiKey();
    return k != null && k.isNotEmpty;
  }

  /// 应用提供商预设
  /// 将提供商的终端地址和名称写入存储。
  /// [p] 要应用的 ProviderPreset 实例
  static Future<void> applyProvider(ProviderPreset p) async {
    await _storage.write(key: _keyEndpoint, value: p.endpoint);
    await _storage.write(key: _keyProvider, value: p.name);
  }

  /// 应用模型选择
  /// 将选中的模型 ID 写入存储。
  /// [modelId] 模型标识符
  static Future<void> applyModel(String modelId) async {
    await _storage.write(key: _keyModel, value: modelId);
  }

  /// 获取所有提供商的名称列表
  static List<String> get providerNames => _providers.map((p) => p.name).toList();
  /// 根据名称查找提供商预设
  /// [name] 提供商名称
  /// 返回对应的 ProviderPreset，找不到则返回 null
  static ProviderPreset? getProviderByName(String name) {
    try { return _providers.firstWhere((p) => p.name == name); } catch (_) { return null; }
  }

  /// 获取指定提供商的所有模型列表
  /// [providerName] 提供商名称
  /// 返回模型列表，找不到提供商则返回空列表
  static List<ModelPreset> getModelsForProvider(String providerName) {
    final p = getProviderByName(providerName);
    return p?.models ?? [];
  }
}
