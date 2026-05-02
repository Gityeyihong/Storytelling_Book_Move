import 'package:flutter/material.dart';
import 'package:huaben/core/api/api_config.dart';
import 'package:huaben/features/settings/presentation/log_viewer_screen.dart';
import 'package:dio/dio.dart';

class ApiSettingsScreen extends StatefulWidget {
  const ApiSettingsScreen({super.key});

  @override
  State<ApiSettingsScreen> createState() => _ApiSettingsScreenState();
}

class _ApiSettingsScreenState extends State<ApiSettingsScreen> {
  final _endpointCtrl = TextEditingController();
  final _keyCtrl = TextEditingController();
  final _customModelCtrl = TextEditingController();
  bool _obscureKey = true;
  bool _isTesting = false;
  String? _testResult;
  bool _testSuccess = false;
  String _selectedProvider = 'DeepSeek';
  String _selectedModel = 'deepseek-chat';
  bool _useCustomModel = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final ep = await ApiConfig.getEndpoint();
    final key = await ApiConfig.getApiKey();
    final model = await ApiConfig.getModel();
    final provider = await ApiConfig.getProvider();

    _endpointCtrl.text = ep;
    _keyCtrl.text = key ?? '';
    _customModelCtrl.text = '';

    // Check if model matches a preset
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
    if (!found && model != ApiConfig.defaultModel) {
      _customModelCtrl.text = model;
      _useCustomModel = true;
    }
    setState(() {});
  }

  Future<void> _save() async {
    if (_useCustomModel && _customModelCtrl.text.trim().isNotEmpty) {
      await ApiConfig.setModel(_customModelCtrl.text.trim());
    } else {
      await ApiConfig.setModel(_selectedModel);
    }
    await ApiConfig.setEndpoint(_endpointCtrl.text.trim());
    await ApiConfig.setApiKey(_keyCtrl.text.trim());
    if (mounted) {
      final normalized = ApiConfig.normalizeEndpoint(_endpointCtrl.text.trim());
      _endpointCtrl.text = normalized;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('配置已保存'), duration: Duration(seconds: 1)),
      );
    }
  }

  void _selectProvider(String name) {
    final p = ApiConfig.getProviderByName(name);
    if (p == null) return;
    ApiConfig.applyProvider(p);
    _endpointCtrl.text = p.endpoint;
    setState(() {
      _selectedProvider = name;
      _useCustomModel = false;
      if (p.models.isNotEmpty) _selectedModel = p.models.first.modelId;
    });
  }

  void _selectModel(String modelId) {
    ApiConfig.applyModel(modelId);
    setState(() {
      _selectedModel = modelId;
      _useCustomModel = false;
    });
  }

  Future<void> _test() async {
    setState(() { _isTesting = true; _testResult = null; });
    try {
      final dio = Dio(BaseOptions(connectTimeout: const Duration(seconds: 10), receiveTimeout: const Duration(seconds: 10)));
      final model = _useCustomModel ? _customModelCtrl.text.trim() : _selectedModel;
      final r = await dio.post(_endpointCtrl.text.trim(), data: {
        'model': model, 'messages': [{'role': 'user', 'content': 'Hi'}],
        'max_tokens': 1, 'stream': false,
      }, options: Options(headers: {'Authorization': 'Bearer ${_keyCtrl.text.trim()}', 'Content-Type': 'application/json'}));
      setState(() { _testSuccess = r.statusCode == 200; _testResult = r.statusCode == 200 ? '连接成功！模型: $model' : '状态码: ${r.statusCode}'; _isTesting = false; });
    } on DioException catch (e) {
      setState(() { _testSuccess = false; _testResult = '${switch(e.type){DioExceptionType.connectionTimeout=>'超时',DioExceptionType.connectionError=>'无法连接',DioExceptionType.badResponse=>'HTTP ${e.response?.statusCode}',_=>e.message}}\n${_endpointCtrl.text.trim()}'; _isTesting = false; });
    } catch (e) {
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
    final currentModels = ApiConfig.getModelsForProvider(_selectedProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('API 设置'),
        backgroundColor: theme.colorScheme.surface.withValues(alpha: 0.8),
        actions: [
          IconButton(icon: const Icon(Icons.article_outlined), tooltip: '运行日志',
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const LogViewerScreen()))),
        ],
      ),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        // Provider selector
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

        // Model selector
        if (!_useCustomModel) ...[
          Text('模型', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: theme.colorScheme.primary)),
          const SizedBox(height: 8),
          ...currentModels.map((m) {
            final sel = _selectedModel == m.modelId;
            return Card(
              margin: const EdgeInsets.only(bottom: 6),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12),
                side: BorderSide(color: sel ? theme.colorScheme.primary : Colors.transparent, width: sel ? 2 : 0)),
              child: ListTile(
                title: Row(children: [
                  Text(m.name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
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

        // Custom model toggle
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

        // API Key
        Text('API Key', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: theme.colorScheme.primary)),
        const SizedBox(height: 6),
        TextField(
          controller: _keyCtrl, obscureText: _obscureKey,
          decoration: InputDecoration(
            hintText: 'sk-xxxxxxxxxxxxxxxx',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)), isDense: true,
            suffixIcon: IconButton(icon: Icon(_obscureKey ? Icons.visibility_off : Icons.visibility),
                onPressed: () => setState(() => _obscureKey = !_obscureKey)),
          ),
          style: const TextStyle(fontSize: 13, fontFamily: 'monospace'),
        ),

        const SizedBox(height: 12),

        // Endpoint (collapsible)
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

        // Actions
        Row(children: [
          Expanded(child: OutlinedButton.icon(
            onPressed: _isTesting ? null : _test,
            icon: _isTesting ? const SizedBox(width:16,height:16,child:CircularProgressIndicator(strokeWidth:2)) : const Icon(Icons.wifi_find),
            label: const Text('测试连接'))),
          const SizedBox(width: 12),
          Expanded(child: FilledButton.icon(onPressed: _save, icon: const Icon(Icons.save), label: const Text('保存'))),
        ]),

        if (_testResult != null) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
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
