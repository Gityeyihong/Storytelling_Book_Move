/// 运行日志查看器
///
/// 提供应用运行日志的查看、筛选、刷新和清空功能。
/// 日志按时间倒序显示（最新在上），支持按级别筛选：
/// 全部 / 错误 / 请求 / 响应 / 信息。
/// 底部状态栏显示日志总数和错误数量，并提示自动刷新能力。
///
/// 设计决策：
/// - 使用 StreamSubscription 监听日志变更事件实现自动刷新
/// - 使用 FilterChip 实现级别筛选，点击已选中芯片取消筛选
/// - 日志条目使用 SelectableText 以支持文本复制

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:huaben/core/logger/app_logger.dart';

/// 日志查看器页面 Widget
///
/// 独立页面，通过设置页导航进入。
class LogViewerScreen extends StatefulWidget {
  const LogViewerScreen({super.key});

  @override
  State<LogViewerScreen> createState() => _LogViewerScreenState();
}

/// 日志查看器页面状态
///
/// 管理日志列表、筛选状态、统计计数和实时监听订阅。
class _LogViewerScreenState extends State<LogViewerScreen> {
  /// 日志记录器实例
  final _logger = AppLogger();
  /// 当前显示的日志条目列表（经过筛选和倒序）
  List<LogEntry> _logs = [];
  /// 当前激活的筛选级别，null 表示显示全部
  LogLevel? _filterLevel;
  /// 日志总条数（不受筛选影响）
  int _totalCount = 0;
  /// 错误日志条数
  int _errorCount = 0;
  /// 日志变更监听订阅，用于自动刷新
  StreamSubscription<void>? _sub;

  @override
  void initState() {
    super.initState();
    _loadLogs();
    // 监听日志变更事件，新日志写入时自动刷新
    _sub = _logger.onChanged.listen((_) {
      if (mounted) _loadLogs();
    });
  }

  @override
  void dispose() {
    _sub?.cancel(); // 取消订阅防止内存泄漏
    super.dispose();
  }

  /// 从记录器加载日志数据
  ///
  /// 获取筛选后的日志列表、总数统计和错误计数，
  /// 将日志倒序排列使最新的条目显示在最上方。
  Future<void> _loadLogs() async {
    final logs = await _logger.getLogs(level: _filterLevel);
    final total = await _logger.getCount();
    final errors = await _logger.getErrorCount();
    if (mounted) {
      setState(() {
        // 倒序排列：最新的日志在最前面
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
          // 手动刷新按钮
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: '刷新',
            onPressed: _loadLogs,
          ),
          // 清空所有日志按钮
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
          // 筛选栏
          _buildFilterBar(theme),
          Expanded(
            child: _logs.isEmpty
                // 空状态提示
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
                // 日志条目列表
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    itemCount: _logs.length,
                    itemBuilder: (context, index) =>
                        _buildLogItem(theme, _logs[index]),
                  ),
          ),
          // 底部统计栏
          _buildSummaryBar(theme),
        ],
      ),
    );
  }

  /// 构建日志筛选栏
  ///
  /// 使用水平滚动的 FilterChip 列表，支持以下筛选级别：
  /// 全部 / 错误 / 请求 / 响应 / 信息
  /// 点击已选中的芯片取消筛选，恢复显示全部。
  Widget _buildFilterBar(ThemeData theme) {
    // 筛选选项：(级别, 显示名称) 元组列表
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
                  // 点击已选中的芯片时取消筛选（设为 null）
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

  /// 构建单条日志条目 Widget
  ///
  /// [entry] 日志条目数据对象。
  /// 根据日志级别显示不同的图标和颜色：
  /// - 错误：红色错误图标
  /// - 请求：蓝色上行箭头
  /// - 响应：绿色下行箭头
  /// - 信息：灰色信息图标
  Widget _buildLogItem(ThemeData theme, LogEntry entry) {
    // 根据日志级别匹配图标和颜色
    final (icon, color) = switch (entry.level) {
      LogLevel.error => (Icons.error, Colors.red),
      LogLevel.request => (Icons.arrow_upward, Colors.blue),
      LogLevel.response => (Icons.arrow_downward, Colors.green),
      LogLevel.info => (Icons.info_outline, Colors.grey),
    };

    // 格式化时间戳为 HH:MM:SS 格式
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
              // 使用 SelectableText 允许用户选择和复制日志内容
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

  /// 构建底部统计信息栏
  ///
  /// 显示日志总数和错误数量，以及"有新日志自动刷新"的提示文字。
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
