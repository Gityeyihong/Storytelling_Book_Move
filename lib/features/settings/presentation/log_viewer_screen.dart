import 'dart:async';

import 'package:flutter/material.dart';
import 'package:huaben/core/logger/app_logger.dart';

class LogViewerScreen extends StatefulWidget {
  const LogViewerScreen({super.key});

  @override
  State<LogViewerScreen> createState() => _LogViewerScreenState();
}

class _LogViewerScreenState extends State<LogViewerScreen> {
  final _logger = AppLogger();
  List<LogEntry> _logs = [];
  LogLevel? _filterLevel;
  int _totalCount = 0;
  int _errorCount = 0;
  StreamSubscription<void>? _sub;

  @override
  void initState() {
    super.initState();
    _loadLogs();
    _sub = _logger.onChanged.listen((_) {
      if (mounted) _loadLogs();
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  Future<void> _loadLogs() async {
    final logs = await _logger.getLogs(level: _filterLevel);
    final total = await _logger.getCount();
    final errors = await _logger.getErrorCount();
    if (mounted) {
      setState(() {
        _logs = logs.reversed.toList();
        _totalCount = total;
        _errorCount = errors;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('运行日志'),
        backgroundColor: cs.surface.withValues(alpha: 0.8),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: '刷新',
            onPressed: _loadLogs,
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline),
            tooltip: '清空',
            onPressed: () async {
              await _logger.clearAll();
              await _loadLogs();
            },
          ),
        ],
      ),
      body: Column(
        children: [
          _buildFilterBar(theme),
          Expanded(
            child: _logs.isEmpty
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.inbox_outlined,
                            size: 48,
                            color: cs.onSurface.withValues(alpha: 0.2)),
                        const SizedBox(height: 8),
                        Text(
                          _filterLevel != null ? '该级别暂无日志' : '暂无日志',
                          style: TextStyle(
                              color: cs.onSurface.withValues(alpha: 0.4)),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '发送一条消息后回来查看',
                          style: TextStyle(
                              fontSize: 12,
                              color: cs.onSurface.withValues(alpha: 0.3)),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    itemCount: _logs.length,
                    itemBuilder: (context, index) =>
                        _buildLogItem(theme, _logs[index]),
                  ),
          ),
          _buildSummaryBar(theme),
        ],
      ),
    );
  }

  Widget _buildFilterBar(ThemeData theme) {
    final levels = [
      (null, '全部'),
      (LogLevel.error, '错误'),
      (LogLevel.request, '请求'),
      (LogLevel.response, '响应'),
      (LogLevel.info, '信息'),
    ];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: levels.map((item) {
            final selected = _filterLevel == item.$1;
            return Padding(
              padding: const EdgeInsets.only(right: 6),
              child: FilterChip(
                label: Text(item.$2),
                selected: selected,
                onSelected: (_) {
                  setState(
                      () => _filterLevel = selected ? null : item.$1);
                  _loadLogs();
                },
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildLogItem(ThemeData theme, LogEntry entry) {
    final (icon, color) = switch (entry.level) {
      LogLevel.error => (Icons.error, Colors.red),
      LogLevel.request => (Icons.arrow_upward, Colors.blue),
      LogLevel.response => (Icons.arrow_downward, Colors.green),
      LogLevel.info => (Icons.info_outline, Colors.grey),
    };

    final t = entry.timestamp;
    final time =
        '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}:${t.second.toString().padLeft(2, '0')}';

    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainerHighest
              .withValues(alpha: 0.4),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: color.withValues(alpha: 0.2)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 16, color: color),
            const SizedBox(width: 8),
            Text(time,
                style: TextStyle(
                    fontSize: 11,
                    fontFamily: 'monospace',
                    color: Colors.grey)),
            const SizedBox(width: 8),
            Expanded(
              child: SelectableText(
                entry.message,
                style:
                    const TextStyle(fontSize: 12, fontFamily: 'monospace'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryBar(ThemeData theme) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest
            .withValues(alpha: 0.5),
        border: Border(
            top: BorderSide(
                color: theme.dividerColor.withValues(alpha: 0.3))),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text('共 $_totalCount 条 | 错误 $_errorCount 条',
              style: TextStyle(
                  fontSize: 12,
                  color: theme.colorScheme.onSurfaceVariant)),
          Text('有新日志自动刷新',
              style: TextStyle(fontSize: 11, color: Colors.grey)),
        ],
      ),
    );
  }
}
