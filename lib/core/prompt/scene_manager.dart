/// 场景状态管理模块
///
/// 负责追踪和检测故事叙述过程中的场景状态，包括：
/// - 地点（location）：角色当前所处的地理位置
/// - 时间（timeOfDay）：当前场景的时间段（黎明/清晨/夜晚等）
/// - 天气（weather）：当前场景的天气状况（晴/雨/雪等）
///
/// 通过关键词匹配机制从用户消息中自动提取场景元素，
/// 并为 Prompt 模板提供格式化的场景描述文本。
import 'dart:convert';

/// 场景状态值对象（Value Object）
///
/// 不可变数据结构，持有当前场景的三要素：地点、时间、天气。
/// 通过 [copyWith] 方法生成新实例，实现状态的安全更新。
class SceneState {
  /// 当前场景所处的地点名称，如"酒馆"、"森林"等
  final String location;

  /// 当前场景的时间段描述，如"白天"、"夜晚"、"黄昏"等
  final String timeOfDay;

  /// 当前场景的天气状况描述，如"晴朗"、"下雨"、"下雪"等
  final String weather;

  /// 创建场景状态实例
  ///
  /// 所有参数均为可选，提供合理的默认值以确保初始状态有意义：
  /// - 地点默认为"未知"
  /// - 时间默认为"白天"
  /// - 天气默认为"晴朗"
  const SceneState({
    this.location = '未知',
    this.timeOfDay = '白天',
    this.weather = '晴朗',
  });

  /// 创建当前状态的变体副本
  ///
  /// 仅更新显式传入的参数，未传入的参数保持原值不变。
  /// 这是一种不可变数据模式，避免直接修改字段导致的副作用。
  ///
  /// [location] - 新的地点，null 时保持原值
  /// [timeOfDay] - 新的时间段，null 时保持原值
  /// [weather] - 新的天气，null 时保持原值
  /// 返回一个新的 [SceneState] 实例
  SceneState copyWith({
    String? location,
    String? timeOfDay,
    String? weather,
  }) {
    return SceneState(
      location: location ?? this.location,
      timeOfDay: timeOfDay ?? this.timeOfDay,
      weather: weather ?? this.weather,
    );
  }

  /// 序列化为 JSON 兼容的 Map
  ///
  /// 用于持久化存储或跨层传递场景状态数据
  Map<String, dynamic> toJson() => {
        'location': location,
        'timeOfDay': timeOfDay,
        'weather': weather,
      };

  /// 将场景状态转换为 JSON 字符串
  ///
  /// 重写 toString 以便于日志输出和序列化存储
  @override
  String toString() => jsonEncode(toJson());
}

/// 地点关键词映射表
///
/// 键为中文地点关键词（用于在文本中匹配），值为归一化后的标准地点名称。
/// 设置为顶层 const 变量，编译时常量，避免每次调用时重新创建。
const _locationKeywords = {
  '酒馆': '酒馆',
  '森林': '森林',
  '图书馆': '图书馆',
  '城堡': '城堡',
  '宫殿': '宫殿',
  '海滩': '海滩',
  '码头': '码头',
  '山谷': '山谷',
  '茶馆': '茶馆',
  '广场': '广场',
  '旅店': '旅店',
  '寺庙': '寺庙',
  '市场': '市场',
  '花园': '花园',
  '沙漠': '沙漠',
  '雪山': '雪山',
  '洞穴': '洞穴',
  '村庄': '村庄',
  '城市': '城市',
};

/// 时间段关键词映射表
///
/// 键为中文时间描述词，值为归一化后的标准时间段名称。
/// 例如"夜幕"会映射到"夜晚"，实现同义词归一化。
const _timeKeywords = {
  '黎明': '黎明',
  '清晨': '清晨',
  '早上': '早上',
  '早晨': '早晨',
  '上午': '上午',
  '中午': '中午',
  '下午': '下午',
  '黄昏': '黄昏',
  '傍晚': '傍晚',
  '夜晚': '夜晚',
  '夜幕': '夜晚', // 同义词映射："夜幕"归一化为"夜晚"
  '深夜': '深夜',
  '午夜': '午夜',
  '晚上': '晚上',
};

/// 天气关键词映射表
///
/// 键为中文天气描述词，值为归一化后的标准天气名称。
/// 例如"大雨"、"小雨"均映射到"下雨"，实现同义/变体归一化。
const _weatherKeywords = {
  '下雨': '下雨',
  '大雨': '下雨',    // 强度变体归一化
  '小雨': '下雨',    // 强度变体归一化
  '暴雨': '暴风雨',
  '暴风雨': '暴风雨',
  '下雪': '下雪',
  '雪': '下雪',      // 简写变体归一化
  '小雪': '下雪',    // 强度变体归一化
  '大雪': '下雪',    // 强度变体归一化
  '多云': '多云',
  '阴天': '阴天',
  '晴天': '晴朗',
  '晴朗': '晴朗',
  '雾': '雾天',      // 简写变体归一化
  '雾气': '雾天',    // 同义词归一化
  '大风': '大风',
};

/// 场景管理器
///
/// 负责维护当前故事场景的状态，并通过对用户消息的关键词分析
/// 自动检测和更新场景元素（地点、时间、天气）。
/// 
/// 设计决策：
/// - 采用关键词匹配而非 AI 分析，确保检测的确定性和低延迟
/// - 使用不可变 [SceneState] + copyWith 模式，保证状态更新的安全性
/// - 支持 JSON 序列化/反序列化，便于持久化存储场景状态
class SceneManager {
  /// 当前场景的内部状态，使用私有字段保护直接修改
  SceneState _state;

  /// 创建场景管理器，初始化为默认场景状态
  ///
  /// 默认场景：地点=未知，时间=白天，天气=晴朗
  SceneManager() : _state = const SceneState();

  /// 从 JSON 字符串恢复场景管理器状态
  ///
  /// [json] - 之前通过 [toJson] 序列化的 JSON 字符串
  /// 解析失败时优雅降级，使用默认 SceneState 初始化
  SceneManager.fromJson(String json) : _state = const SceneState() {
    try {
      final map = jsonDecode(json) as Map<String, dynamic>;
      _state = SceneState(
        // JSON 中可能缺少字段，使用 ?? 提供默认值
        location: map['location'] as String? ?? '未知',
        timeOfDay: map['timeOfDay'] as String? ?? '白天',
        weather: map['weather'] as String? ?? '晴朗',
      );
    } catch (_) {
      // 解析失败时保持默认状态，不做异常抛出
    }
  }

  /// 获取当前场景状态的只读副本
  ///
  /// 通过 getter 暴露状态，外部代码无法直接修改 [_state] 字段
  SceneState get sceneState => _state;

  /// 手动更新场景状态
  ///
  /// 支持部分更新：仅更新传入的参数，未传入的保持原值。
  /// [location] - 新的地点，null 时不更新
  /// [timeOfDay] - 新的时间段，null 时不更新
  /// [weather] - 新的天气，null 时不更新
  void updateScene({
    String? location,
    String? timeOfDay,
    String? weather,
  }) {
    _state = _state.copyWith(
      location: location,
      timeOfDay: timeOfDay,
      weather: weather,
    );
  }

  /// 从文本中检测所有出现的地点
  ///
  /// [text] - 待分析的文本内容（通常是用户消息）
  /// 返回检测到的地点名称列表，按首次出现顺序排列。
  /// 使用 [_locationKeywords] 映射表进行关键词匹配。
  List<String> detectLocations(String text) {
    final found = <String>[];
    for (final keyword in _locationKeywords.keys) {
      // 使用 contains 做子串匹配，支持"在酒馆里"这类嵌入了关键词的文本
      if (text.contains(keyword)) {
        found.add(_locationKeywords[keyword]!);
      }
    }
    return found;
  }

  /// 从文本中检测时间段
  ///
  /// [text] - 待分析的文本内容
  /// 返回第一个匹配到的时间段标准名称，未匹配时返回 null。
  /// 遍历顺序由 [_timeKeywords] Map 的键顺序决定。
  String? detectTimeOfDay(String text) {
    for (final keyword in _timeKeywords.keys) {
      if (text.contains(keyword)) {
        return _timeKeywords[keyword];
      }
    }
    return null;
  }

  /// 从文本中检测天气状况
  ///
  /// [text] - 待分析的文本内容
  /// 返回第一个匹配到的天气标准名称，未匹配时返回 null。
  /// 遍历顺序由 [_weatherKeywords] Map 的键顺序决定。
  String? detectWeather(String text) {
    for (final keyword in _weatherKeywords.keys) {
      if (text.contains(keyword)) {
        return _weatherKeywords[keyword];
      }
    }
    return null;
  }

  /// 分析用户消息并自动更新场景状态
  ///
  /// [content] - 用户发送的消息文本
  ///
  /// 综合分析地点、时间、天气三个维度：
  /// - 地点：取第一个检测到的地点（只选最相关的）
  /// - 时间/天气：取第一个匹配到的值
  /// - 未检测到的维度保持当前状态不变（通过 copyWith 的 null 语义实现）
  void analyzeMessage(String content) {
    // 检测并更新地点：只取第一个匹配结果
    final locations = detectLocations(content);
    if (locations.isNotEmpty) {
      _state = _state.copyWith(location: locations.first);
    }
    // 检测并更新时间段
    final time = detectTimeOfDay(content);
    if (time != null) {
      _state = _state.copyWith(timeOfDay: time);
    }
    // 检测并更新天气
    final weather = detectWeather(content);
    if (weather != null) {
      _state = _state.copyWith(weather: weather);
    }
  }

  /// 生成格式化的场景描述文本
  ///
  /// 用于注入到 LLM Prompt 中，让 AI 了解当前场景上下文。
  /// 格式：[当前场景] 地点：xxx | 时间：xxx | 天气：xxx
  String generateSceneDescription() {
    return '[当前场景] 地点：${_state.location} | 时间：${_state.timeOfDay} | 天气：${_state.weather}';
  }

  /// 序列化场景状态为 JSON 字符串
  ///
  /// 用于持久化存储，可通过 [SceneManager.fromJson] 恢复
  String toJson() => _state.toString();
}
