/// 情绪-表情映射文件（expression_map.dart）
/// 提供从情绪文字到 Emoji 表情的映射功能。
/// 内置默认映射表，支持通过 JSON 导入自定义映射。
/// 主要用于在对话界面中根据 AI 返回的情绪标签显示对应的表情符号。

import 'dart:convert';

/// 默认的情绪到 Emoji 映射表（私有常量）
/// 键为中文情绪词，值为对应的 Emoji 表情符号。
const _defaultMapping = <String, String>{
  '开心': '😊',
  '悲伤': '😢',
  '生气': '😡',
  '惊讶': '😲',
  '恐惧': '😨',
  '厌恶': '🤢',
  '爱意': '😍',
  '平静': '😌',
  '期待': '🤩',
  '失望': '😞',
  '得意': '😏',
  '害羞': '😳',
  '困惑': '🤔',
  '无聊': '😑',
  '疲惫': '😫',
  '紧张': '😰',
  '自豪': '😤',
  '同情': '🫂',
  '感激': '🥹',
  '好奇': '🧐',
};

/// 默认 Emoji：当无法匹配情绪时使用的回退表情
const _defaultEmoji = '🤔';

/// 表情映射类
/// 管理情绪词到 Emoji 的映射关系，支持默认映射和自定义映射合并。
/// 用户提供的自定义映射会覆盖同名的默认映射条目。
class ExpressionMap {
  /// 内部映射表，合并了默认映射和用户自定义映射
  final Map<String, String> _mapping;

  /// 构造函数
  /// [customMapping] 可选的自定义映射表，会与默认映射合并
  /// 用户自定义的条目优先级高于默认映射
  ExpressionMap({Map<String, String>? customMapping})
      : _mapping = {
          ..._defaultMapping,
          // 展开自定义映射，同键名会覆盖默认值（因为 dart 的展开语法会保留后面的值）
          if (customMapping != null) ...customMapping,
        };

  /// 从 JSON 字符串构造 ExpressionMap
  /// [json] JSON 格式的映射字符串，如 '{"开心":"😄","悲伤":"😭"}'
  /// 如果 json 为 null、空、或解析失败，返回仅包含默认映射的实例
  factory ExpressionMap.fromJson(String? json) {
    if (json == null || json.isEmpty) {
      return ExpressionMap();
    }
    try {
      final map = jsonDecode(json) as Map<String, dynamic>;
      // 将 JSON 中的值统一转为字符串
      final customMapping = map.map(
        (k, v) => MapEntry(k, v.toString()),
      );
      return ExpressionMap(customMapping: customMapping);
    } catch (_) {
      // 解析失败时返回默认映射
      return ExpressionMap();
    }
  }

  /// 根据情绪词获取对应的 Emoji
  /// [emotion] 情绪词（会去除首尾空白）
  /// 返回对应的 Emoji 表情，找不到匹配则返回默认表情 🤔
  String getEmoji(String emotion) {
    final key = emotion.trim();
    return _mapping[key] ?? _defaultEmoji;
  }

  /// 检查是否支持指定的情绪词
  /// [emotion] 情绪词（会去除首尾空白）
  /// 返回 true 表示映射表中存在该情绪词
  bool supportsEmotion(String emotion) {
    final key = emotion.trim();
    return _mapping.containsKey(key);
  }

  /// 获取当前支持的所有情绪词列表
  List<String> get supportedEmotions => _mapping.keys.toList();
}
