/// 应用日志系统文件（app_logger.dart）
/// 提供完整的日志记录、存储和查询功能。
/// 日志分为四个级别：info（信息）、request（请求）、response（响应）、error（错误）。
/// 日志通过 SharedPreferences 持久化，自动清理过期和超量条目。
/// 使用单例模式确保全局唯一的日志实例，支持 Stream 监听日志变化。

import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 日志级别枚举
/// info: 一般信息日志
/// request: API 请求日志
/// response: API 响应日志
/// error: 错误日志
enum LogLevel { info, request, response, error }

/// 日志条目数据类
/// 表示一条日志记录，包含时间戳、级别和消息内容。
class LogEntry {
  /// 日志产生的时间戳
  final DateTime timestamp;
  /// 日志级别
  final LogLevel level;
  /// 日志消息文本
  final String message;

  const LogEntry({
    required this.timestamp,
    required this.level,
    required this.message,
  });

  /// 序列化为 JSON Map，用于存储
  /// t: 时间戳（毫秒），l: 级别索引，m: 消息内容
  Map<String, dynamic> toJson() => {
        't': timestamp.millisecondsSinceEpoch,
        'l': level.index,
        'm': message,
      };

  /// 从 JSON Map 反序列化
  /// [json] 包含 t, l, m 键的 Map
  factory LogEntry.fromJson(Map<String, dynamic> json) => LogEntry(
        timestamp:
            DateTime.fromMillisecondsSinceEpoch(json['t'] as int),
        level: LogLevel.values[json['l'] as int],
        message: json['m'] as String,
      );
}

/// 应用日志记录器
/// 单例模式，管理日志的内存缓存和持久化存储。
/// 支持自动清理超时日志、限制最大条目数，以及按级别/时间筛选查询。
class AppLogger {
  // 单例实现
  static final AppLogger _instance = AppLogger._();
  /// 工厂构造函数，始终返回同一个实例
  factory AppLogger() => _instance;
  AppLogger._();

  // SharedPreferences 存储键
  static const _key = 'app_logs';
  // 最大存储条目数，超出时从最旧的开始删除
  static const _maxEntries = 500;
  // 最大保留时间（小时），超出时间范围的日志自动清理
  static const _maxAgeHours = 24;

  // 内存中的日志列表
  final List<LogEntry> _logs = [];
  // 标记是否已从存储加载日志
  bool _loaded = false;
  // SharedPreferences 实例缓存
  SharedPreferences? _prefs;

  // 广播流控制器，用于通知日志内容变更
  final _controller = StreamController<void>.broadcast();
  /// 日志变更通知流
  Stream<void> get onChanged => _controller.stream;

  /// 获取 SharedPreferences 实例的异步 getter
  /// 首次调用时初始化，后续返回缓存的实例
  Future<SharedPreferences> get _prefsAsync async {
    _prefs ??= await SharedPreferences.getInstance();
    return _prefs!;
  }

  /// 确保日志已从存储中加载到内存
  /// 仅执行一次加载，后续调用直接返回。
  Future<void> _ensureLoaded() async {
    if (_loaded) return;
    final prefs = await _prefsAsync;
    final raw = prefs.getString(_key);
    if (raw != null && raw.isNotEmpty) {
      try {
        final list = jsonDecode(raw) as List<dynamic>;
        _logs.addAll(list
            .map((e) => LogEntry.fromJson(e as Map<String, dynamic>)));
      } catch (_) {
        // 解析失败时忽略，使用空列表
      }
    }
    _loaded = true;
  }

  /// 将内存中的日志持久化到 SharedPreferences
  Future<void> _save() async {
    final prefs = await _prefsAsync;
    final data = _logs.map((e) => e.toJson()).toList();
    await prefs.setString(_key, jsonEncode(data));
    // 通知监听者日志已变更
    _controller.add(null);
  }

  /// 清理过期和超量的日志条目
  /// 先按时间清理（超过 _maxAgeHours），再按数量清理（超过 _maxEntries）
  void _cleanup() {
    final cutoff =
        DateTime.now().subtract(const Duration(hours: _maxAgeHours));
    // 移除超过保留时间的日志
    _logs.removeWhere((e) => e.timestamp.isBefore(cutoff));
    // 如果数量仍超限，从最旧的开始移除
    while (_logs.length > _maxEntries) {
      _logs.removeAt(0);
    }
  }

  /// 记录一条日志
  /// [level] 日志级别
  /// [message] 日志消息内容
  /// 在调试模式下，同时通过 debugPrint 输出到控制台。
  Future<void> log(LogLevel level, String message) async {
    await _ensureLoaded();
    _logs.add(LogEntry(
      timestamp: DateTime.now(),
      level: level,
      message: message,
    ));
    // 每次写入后执行清理
    _cleanup();
    await _save();

    // 调试模式下输出到控制台
    if (kDebugMode) {
      final prefix = switch (level) {
        LogLevel.info => '[INFO]',
        LogLevel.request => '[REQ]',
        LogLevel.response => '[RESP]',
        LogLevel.error => '[ERR]',
      };
      debugPrint('$prefix $message');
    }
  }

  /// 记录一条信息级别日志
  Future<void> info(String msg) => log(LogLevel.info, msg);
  /// 记录一条请求级别日志（API 请求相关）
  Future<void> request(String msg) => log(LogLevel.request, msg);
  /// 记录一条响应级别日志（API 响应相关）
  Future<void> response(String msg) => log(LogLevel.response, msg);
  /// 记录一条错误级别日志
  Future<void> error(String msg) => log(LogLevel.error, msg);

  /// 获取日志列表，支持按级别和时间筛选
  /// [level] 可选，仅返回指定级别的日志
  /// [since] 可选，仅返回该时间之后的日志
  /// 返回筛选后的 LogEntry 列表
  Future<List<LogEntry>> getLogs({LogLevel? level, DateTime? since}) async {
    await _ensureLoaded();
    return _logs.where((e) {
      if (level != null && e.level != level) return false;
      if (since != null && e.timestamp.isBefore(since)) return false;
      return true;
    }).toList();
  }

  /// 获取日志总数量
  Future<int> getCount() async {
    await _ensureLoaded();
    return _logs.length;
  }

  /// 获取错误级别日志的数量
  Future<int> getErrorCount() async {
    await _ensureLoaded();
    return _logs.where((e) => e.level == LogLevel.error).length;
  }

  /// 清除所有日志
  Future<void> clearAll() async {
    _logs.clear();
    await _save();
  }
}
