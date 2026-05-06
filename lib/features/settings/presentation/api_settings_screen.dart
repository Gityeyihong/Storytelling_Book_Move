/// API 配置界面
///
/// 提供 AI API 连接的完整配置管理功能：
/// - 服务商选择（DeepSeek、OpenAI 等）
/// - 模型选择（预设模型 / 自定义模型）
/// - API Key 输入与管理
/// - 自定义 Endpoint 高级配置
/// - 连接测试功能
///
/// 配置数据通过 [ApiConfig] 持久化保存，
/// 界面恢复时自动加载已有配置。
///
/// 设计决策：
/// - 使用 StatefulWidget 管理本地表单状态（非 Riverpod），
///   因为 API 配置属于应用级持久化设置，不需要全局响应式状态
/// - 服务商和模型使用预设配置表（allProviders）以简化用户操作
/// - 支持自定义模型 ID 作为高级选项

import 'package:flutter/material.dart';
import 'package:huaben/core/api/api_config.dart';
import 'package:huaben/features/settings/presentation/log_viewer_screen.dart';
import 'package:dio/dio.dart';

/// API 设置页 Widget
///
/// 独立页面，通过 Navigator.push 进入，
/// 包含服务商、模型、Key、Endpoint 的完整配置表单。
class ApiSettingsScreen extends StatefulWidget {
  const ApiSettingsScreen({super.key});

  @override
  State<ApiSettingsScreen> createState() => _ApiSettingsScreenState();
}

/// API 设置页状态
///
/// 管理配置表单的文本控制器、选中项状态、连接测试状态等。
class _ApiSettingsScreenState extends State<ApiSettingsScreen> {
  /// Endpoint 地址输入控制器
  final _endpointCtrl = TextEditingController();
  /// API Key 输入控制器
  final _keyCtrl = TextEditingController();
  /// 自定义模型名称输入控制器
  final _customModelCtrl = TextEditingController();
  /// 是否隐藏 API Key 显示
  bool _obscureKey = true;
  /// 是否正在进行连接测试
  bool _isTesting = false;
  /// 连接测试结果文本
  String? _testResult;
  /// 连接测试是否成功
  bool _testSuccess = false;
  /// 当前选中的服务商名称
  String _selectedProvider = 'DeepSeek';
  /// 当前选中的模型 ID
  String _selectedModel = 'deepseek-chat';
  /// 是否使用自定义模型名称（覆盖预设列表）
  bool _useCustomModel = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  /// 从持久化存储加载已有 API 配置
  ///
  /// 读取 Endpoint、Key、Model、Provider，
  /// 自动匹配预设模型或切换到自定义模型模式。
  Future<void> _load() async {
    final ep = await ApiConfig.getEndpoint();
    final key = await ApiConfig.getApiKey();
    final model = await ApiConfig.getModel();
    final provider = await ApiConfig.getProvider();

    _endpointCtrl.text = ep;
    _keyCtrl.text = key ?? '';
    _customModelCtrl.text = '';

    // 检查已保存的 model 是否匹配任一预设模型
    bool found = false;
    for (final p in allProviders) {
      for (final m in p.models) {
        if (m.modelId == model) {
          setState(() {
            _selectedProvider = p.name;
            _selectedModel = model;
            _useCustomModel = false;
          });
          found = true;
          break;
        }
      }
      if (found) break;
    }
    // 未匹配到预设且不是默认模型时，启用自定义模式
    if (!found && model != ApiConfig.defaultModel) {
      _customModelCtrl.text = model;
      _useCustomModel = true;
    }
    setState(() {});
  }

  /// 保存当前配置到持久化存储
  ///
  /// 根据是否自定义模型模式选择保存逻辑，
  /// 保存 Endpoint 和 Key，并自动规范化 Endpoint 地址。
  Future<void> _save() async {
    // 自定义模式使用手动输入的模型名，否则使用预设
    if (_useCustomModel && _customModelCtrl.text.trim().isNotEmpty) {
      await ApiConfig.setModel(_customModelCtrl.text.trim());
    } else {
      await ApiConfig.setModel(_selectedModel);
    }
    await ApiConfig.setEndpoint(_endpointCtrl.text.trim());
    await ApiConfig.setApiKey(_keyCtrl.text.trim());
    if (mounted) {
      // 规范化 Endpoint 地址（去除尾部斜杠等）
      final normalized = ApiConfig.normalizeEndpoint(_endpointCtrl.text.trim());
      _endpointCtrl.text = normalized;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('配置已保存'), duration: Duration(seconds: 1)),
      );
    }
  }

  /// 选择服务商
  ///
  /// [name] 服务商名称，需在 [allProviders] 中存在。
  /// 自动应用该服务商的默认 Endpoint 和模型列表。
  void _selectProvider(String name) {
    final p = ApiConfig.getProviderByName(name);
    if (p == null) return;
    ApiConfig.applyProvider(p);
    _endpointCtrl.text = p.endpoint;
    setState(() {
      _selectedProvider = name;
      _useCustomModel = false;
      // 默认选第一个模型
      if (p.models.isNotEmpty) _selectedModel = p.models.first.modelId;
    });
  }

  /// 选择预设模型
  ///
  /// [modelId] 模型标识符，需在当前服务商模型列表中存在。
  void _selectModel(String modelId) {
    ApiConfig.applyModel(modelId);
    setState(() {
      _selectedModel = modelId;
      _useCustomModel = false;
    });
  }

  /// 测试 API 连接
  ///
  /// 向配置的 Endpoint 发送一个最小请求（max_tokens=1, 单条消息"Hi"），
  /// 根据返回状态码或异常类型判断连接是否成功。
  /// 测试结果通过 _testResult 和 _testSuccess 展示给用户。
  Future<void> _test() async {
    setState(() { _isTesting = true; _testResult = null; });
    try {
      // 创建独立 Dio 实例，避免影响全局配置
      final dio = Dio(BaseOptions(connectTimeout: const Duration(seconds: 10), receiveTimeout: const Duration(seconds: 10)));
      // 根据自定义模式选择模型名
      final model = _useCustomModel ? _customModelCtrl.text.trim() : _selectedModel;
      final r = await dio.post(_endpointCtrl.text.trim(), data: {
        'model': model, 'messages': [{'role': 'user', 'content': 'Hi'}],
        'max_tokens': 1, 'stream': false,
      }, options: Options(headers: {'Authorization': 'Bearer ${_keyCtrl.text.trim()}', 'Content-Type': 'application/json'}));
      // 状态码 200 视为成功
      setState(() { _testSuccess = r.statusCode == 200; _testResult = r.statusCode == 200 ? '连接成功！模型: $model' : '状态码: ${r.statusCode}'; _isTesting = false; });
    } on DioException catch (e) {
      // 根据异常类型给出中文错误提示
      setState(() { _testSuccess = false; _testResult = '${switch(e.type){DioExceptionType.connectionTimeout=>'超时',DioExceptionType.connectionError=>'无法连接',DioExceptionType.badResponse=>'HTTP ${e.response?.statusCode}',_=>e.message}}\n${_endpointCtrl.text.trim()}'; _isTesting = false; });
    } catch (e) {
      // 捕获其他未知异常
      setState(() { _testSuccess = false; _testResult = '$e'; _isTesting = false; });
    }
  }

  @override
  void dispose() {
    _endpointCtrl.dispose(); _keyCtrl.dispose(); _customModelCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // 获取当前选中服务商的可用模型列表
    final currentModels = ApiConfig.getModelsForProvider(_selectedProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('API 设置'),
        backgroundColor: theme.colorScheme.surface.withValues(alpha: 0.8),
        actions: [
          // 快捷跳转到日志查看页
          IconButton(icon: const Icon(Icons.article_outlined), tooltip: '运行日志',
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const LogViewerScreen()))),
        ],
      ),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        // --- 服务商选择器 ---
        Text('服务商', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: theme.colorScheme.primary)),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 8, children: allProviders.map((p) {
          final sel = _selectedProvider == p.name;
          return GestureDetector(
            onTap: () => _selectProvider(p.name),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                // 选中状态使用主色调容器色
                color: sel ? theme.colorScheme.primaryContainer : theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
                border: Border.all(color: sel ? theme.colorScheme.primary : Colors.transparent, width: sel ? 2 : 0),
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Text(p.emoji, style: const TextStyle(fontSize: 18)),
                const SizedBox(width: 6),
                Text(p.name, style: TextStyle(fontWeight: sel ? FontWeight.w700 : FontWeight.w500)),
              ]),
            ),
          );
        }).toList()),

        const SizedBox(height: 20),

        // --- 模型选择器（非自定义模式） ---
        if (!_useCustomModel) ...[
          Text('模型', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: theme.colorScheme.primary)),
          const SizedBox(height: 8),
          // 遍历当前服务商的所有模型
          ...currentModels.map((m) {
            final sel = _selectedModel == m.modelId;
            return Card(
              margin: const EdgeInsets.only(bottom: 6),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12),
                side: BorderSide(color: sel ? theme.colorScheme.primary : Colors.transparent, width: sel ? 2 : 0)),
              child: ListTile(
                title: Row(children: [
                  Text(m.name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
                  // 支持思维链（推理）的模型显示特殊标识
                  if (m.hasReasoning) ...[const SizedBox(width: 6),
                    Container(padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(color: Colors.amber.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(6)),
                      child: const Text('思维链', style: TextStyle(fontSize: 10, color: Colors.amber)))],
                ]),
                subtitle: Text(m.description, style: const TextStyle(fontSize: 12)),
                trailing: sel ? Icon(Icons.check_circle, color: theme.colorScheme.primary) : null,
                onTap: () => _selectModel(m.modelId),
              ),
            );
          }),
        ],

        // --- 自定义模型开关 ---
        SwitchListTile(
          title: const Text('自定义模型'),
          subtitle: const Text('手动输入模型名称'),
          value: _useCustomModel,
          onChanged: (v) => setState(() => _useCustomModel = v),
          contentPadding: EdgeInsets.zero,
        ),
        if (_useCustomModel)
          TextField(
            controller: _customModelCtrl,
            decoration: InputDecoration(
              hintText: '例如: deepseek-chat',
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              isDense: true,
            ),
            style: const TextStyle(fontSize: 13, fontFamily: 'monospace'),
          ),

        const SizedBox(height: 16),

        // --- API Key 输入 ---
        Text('API Key', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: theme.colorScheme.primary)),
        const SizedBox(height: 6),
        TextField(
          controller: _keyCtrl, obscureText: _obscureKey,
          decoration: InputDecoration(
            hintText: 'sk-xxxxxxxxxxxxxxxx',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)), isDense: true,
            // 切换 Key 可见/隐藏的图标按钮
            suffixIcon: IconButton(icon: Icon(_obscureKey ? Icons.visibility_off : Icons.visibility),
                onPressed: () => setState(() => _obscureKey = !_obscureKey)),
          ),
          style: const TextStyle(fontSize: 13, fontFamily: 'monospace'),
        ),

        const SizedBox(height: 12),

        // --- 高级：自定义 Endpoint（可折叠） ---
        ExpansionTile(
          title: const Text('高级：自定义 Endpoint', style: TextStyle(fontSize: 13)),
          children: [
            TextField(
              controller: _endpointCtrl,
              decoration: InputDecoration(
                hintText: 'https://api.deepseek.com/v1/chat/completions',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)), isDense: true,
              ),
              style: const TextStyle(fontSize: 12, fontFamily: 'monospace'),
            ),
            const SizedBox(height: 8),
          ],
        ),

        const SizedBox(height: 16),

        // --- 操作按钮：测试连接 + 保存 ---
        Row(children: [
          Expanded(child: OutlinedButton.icon(
            onPressed: _isTesting ? null : _test,
            icon: _isTesting ? const SizedBox(width:16,height:16,child:CircularProgressIndicator(strokeWidth:2)) : const Icon(Icons.wifi_find),
            label: const Text('测试连接'))),
          const SizedBox(width: 12),
          Expanded(child: FilledButton.icon(onPressed: _save, icon: const Icon(Icons.save), label: const Text('保存'))),
        ]),

        // --- 测试结果显示 ---
        if (_testResult != null) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              // 成功绿色，失败红色
              color: (_testSuccess ? Colors.green : Colors.red).withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: (_testSuccess ? Colors.green : Colors.red).withValues(alpha: 0.3)),
            ),
            child: Row(children: [
              Icon(_testSuccess ? Icons.check_circle : Icons.error, color: _testSuccess ? Colors.green : Colors.red, size: 20),
              const SizedBox(width: 8),
              Expanded(child: Text(_testResult!, style: TextStyle(color: _testSuccess ? Colors.green : Colors.red, fontFamily: 'monospace', fontSize: 12))),
            ]),
          ),
        ],
      ]),
    );
  }
}
