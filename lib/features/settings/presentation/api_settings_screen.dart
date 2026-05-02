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
  final _endpointController = TextEditingController();
  final _apiKeyController = TextEditingController();
  final _modelController = TextEditingController();
  bool _obscureKey = true;
  bool _isTesting = false;
  String? _testResult;
  bool _testSuccess = false;

  @override
  void initState() {
    super.initState();
    _loadConfig();
  }

  Future<void> _loadConfig() async {
    final endpoint = await ApiConfig.getEndpoint();
    final apiKey = await ApiConfig.getApiKey();
    final model = await ApiConfig.getModel();

    _endpointController.text = endpoint;
    _apiKeyController.text = apiKey ?? '';
    _modelController.text = model;
    setState(() {});
  }

  Future<void> _saveConfig() async {
    final rawEndpoint = _endpointController.text.trim();
    final normalized = ApiConfig.normalizeEndpoint(rawEndpoint);
    await ApiConfig.setEndpoint(rawEndpoint);
    await ApiConfig.setApiKey(_apiKeyController.text.trim());
    await ApiConfig.setModel(_modelController.text.trim());

    // Show normalized endpoint
    _endpointController.text = normalized;

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(rawEndpoint != normalized
              ? '端点已自动修正为:\n$normalized'
              : '配置已保存'),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  Future<void> _applyPreset(String name) async {
    await ApiConfig.applyPreset(name);
    await _loadConfig();
  }

  Future<void> _testConnection() async {
    setState(() {
      _isTesting = true;
      _testResult = null;
    });

    try {
      final dio = Dio(BaseOptions(
        connectTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(seconds: 10),
      ));

      final response = await dio.post(
        _endpointController.text.trim(),
        data: {
          'model': _modelController.text.trim(),
          'messages': [
            {'role': 'user', 'content': 'Hi'},
          ],
          'max_tokens': 1,
          'stream': false,
        },
        options: Options(
          headers: {
            'Authorization': 'Bearer ${_apiKeyController.text.trim()}',
            'Content-Type': 'application/json',
          },
        ),
      );

      setState(() {
        _testSuccess = response.statusCode == 200;
        _testResult = _testSuccess ? '连接成功！' : '状态码: ${response.statusCode}';
        _isTesting = false;
      });
    } on DioException catch (e) {
      setState(() {
        _testSuccess = false;
        final statusCode = e.response?.statusCode;
        final endpoint = _endpointController.text.trim();
        _testResult = switch (e.type) {
          DioExceptionType.connectionTimeout =>
            '连接超时\n请检查网络或 Endpoint 是否可达\n$endpoint',
          DioExceptionType.receiveTimeout =>
            '响应超时\n$endpoint',
          DioExceptionType.connectionError =>
            '无法连接到服务器\n$endpoint',
          DioExceptionType.badResponse =>
            'HTTP $statusCode\nEndpoint: $endpoint\n${_extractDioError(e.response?.data)}',
          _ => '${e.message}\n$endpoint',
        };
        _isTesting = false;
      });
    } catch (e) {
      setState(() {
        _testSuccess = false;
        _testResult = '错误: $e\n${_endpointController.text.trim()}';
        _isTesting = false;
      });
    }
  }

  String _extractDioError(dynamic data) {
    try {
      if (data is Map) return data['error']?['message'] ?? '请检查 Key 和 Endpoint';
      if (data is String) return data.length > 100 ? data.substring(0, 100) : data;
      return '请检查 Key 和 Endpoint';
    } catch (_) {
      return '请检查 Key 和 Endpoint';
    }
  }

  @override
  void dispose() {
    _endpointController.dispose();
    _apiKeyController.dispose();
    _modelController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('API 设置'),
        backgroundColor: colorScheme.surface.withValues(alpha: 0.8),
        actions: [
          IconButton(
            icon: const Icon(Icons.article_outlined),
            tooltip: '运行日志',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const LogViewerScreen()),
              );
            },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Provider presets
          Text('快速配置', style: theme.textTheme.titleSmall?.copyWith(color: colorScheme.primary)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: ApiConfig.presetNames.map((name) {
              return ActionChip(
                label: Text(name),
                onPressed: () => _applyPreset(name),
              );
            }).toList(),
          ),
          const SizedBox(height: 24),

          // API Endpoint
          Text('API Endpoint', style: theme.textTheme.labelMedium),
          const SizedBox(height: 6),
          TextField(
            controller: _endpointController,
            decoration: InputDecoration(
              hintText: 'https://api.deepseek.com/v1/chat/completions',
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              isDense: true,
            ),
            style: const TextStyle(fontSize: 13, fontFamily: 'monospace'),
          ),
          const SizedBox(height: 16),

          // API Key
          Text('API Key', style: theme.textTheme.labelMedium),
          const SizedBox(height: 6),
          TextField(
            controller: _apiKeyController,
            obscureText: _obscureKey,
            decoration: InputDecoration(
              hintText: 'sk-xxxxxxxxxxxxxxxx',
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              isDense: true,
              suffixIcon: IconButton(
                icon: Icon(_obscureKey ? Icons.visibility_off : Icons.visibility),
                onPressed: () => setState(() => _obscureKey = !_obscureKey),
              ),
            ),
            style: const TextStyle(fontSize: 13, fontFamily: 'monospace'),
          ),
          const SizedBox(height: 16),

          // Model
          Text('模型名称', style: theme.textTheme.labelMedium),
          const SizedBox(height: 6),
          TextField(
            controller: _modelController,
            decoration: InputDecoration(
              hintText: 'deepseek-chat',
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              isDense: true,
            ),
            style: const TextStyle(fontSize: 13, fontFamily: 'monospace'),
          ),
          const SizedBox(height: 24),

          // Action buttons
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _isTesting ? null : _testConnection,
                  icon: _isTesting
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.wifi_find),
                  label: const Text('测试连接'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton.icon(
                  onPressed: _saveConfig,
                  icon: const Icon(Icons.save),
                  label: const Text('保存配置'),
                ),
              ),
            ],
          ),

          // Test result
          if (_testResult != null) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: _testSuccess
                    ? Colors.green.withValues(alpha: 0.1)
                    : Colors.red.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: _testSuccess
                      ? Colors.green.withValues(alpha: 0.3)
                      : Colors.red.withValues(alpha: 0.3),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    _testSuccess ? Icons.check_circle : Icons.error,
                    color: _testSuccess ? Colors.green : Colors.red,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _testResult!,
                      style: TextStyle(
                        color: _testSuccess ? Colors.green : Colors.red,
                        fontFamily: 'monospace',
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
