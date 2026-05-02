import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum LogLevel { info, request, response, error }

class LogEntry {
  final DateTime timestamp;
  final LogLevel level;
  final String message;

  const LogEntry({
    required this.timestamp,
    required this.level,
    required this.message,
  });

  Map<String, dynamic> toJson() => {
        't': timestamp.millisecondsSinceEpoch,
        'l': level.index,
        'm': message,
      };

  factory LogEntry.fromJson(Map<String, dynamic> json) => LogEntry(
        timestamp:
            DateTime.fromMillisecondsSinceEpoch(json['t'] as int),
        level: LogLevel.values[json['l'] as int],
        message: json['m'] as String,
      );
}

class AppLogger {
  static final AppLogger _instance = AppLogger._();
  factory AppLogger() => _instance;
  AppLogger._();

  static const _key = 'app_logs';
  static const _maxEntries = 500;
  static const _maxAgeHours = 24;

  final List<LogEntry> _logs = [];
  bool _loaded = false;
  SharedPreferences? _prefs;

  final _controller = StreamController<void>.broadcast();
  Stream<void> get onChanged => _controller.stream;

  Future<SharedPreferences> get _prefsAsync async {
    _prefs ??= await SharedPreferences.getInstance();
    return _prefs!;
  }

  Future<void> _ensureLoaded() async {
    if (_loaded) return;
    final prefs = await _prefsAsync;
    final raw = prefs.getString(_key);
    if (raw != null && raw.isNotEmpty) {
      try {
        final list = jsonDecode(raw) as List<dynamic>;
        _logs.addAll(list
            .map((e) => LogEntry.fromJson(e as Map<String, dynamic>)));
      } catch (_) {}
    }
    _loaded = true;
  }

  Future<void> _save() async {
    final prefs = await _prefsAsync;
    final data = _logs.map((e) => e.toJson()).toList();
    await prefs.setString(_key, jsonEncode(data));
    _controller.add(null);
  }

  void _cleanup() {
    final cutoff =
        DateTime.now().subtract(const Duration(hours: _maxAgeHours));
    _logs.removeWhere((e) => e.timestamp.isBefore(cutoff));
    while (_logs.length > _maxEntries) {
      _logs.removeAt(0);
    }
  }

  Future<void> log(LogLevel level, String message) async {
    await _ensureLoaded();
    _logs.add(LogEntry(
      timestamp: DateTime.now(),
      level: level,
      message: message,
    ));
    _cleanup();
    await _save();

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

  Future<void> info(String msg) => log(LogLevel.info, msg);
  Future<void> request(String msg) => log(LogLevel.request, msg);
  Future<void> response(String msg) => log(LogLevel.response, msg);
  Future<void> error(String msg) => log(LogLevel.error, msg);

  Future<List<LogEntry>> getLogs({LogLevel? level, DateTime? since}) async {
    await _ensureLoaded();
    return _logs.where((e) {
      if (level != null && e.level != level) return false;
      if (since != null && e.timestamp.isBefore(since)) return false;
      return true;
    }).toList();
  }

  Future<int> getCount() async {
    await _ensureLoaded();
    return _logs.length;
  }

  Future<int> getErrorCount() async {
    await _ensureLoaded();
    return _logs.where((e) => e.level == LogLevel.error).length;
  }

  Future<void> clearAll() async {
    _logs.clear();
    await _save();
  }
}
