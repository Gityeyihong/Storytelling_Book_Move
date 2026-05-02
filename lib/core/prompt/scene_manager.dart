import 'dart:convert';

class SceneState {
  final String location;
  final String timeOfDay;
  final String weather;

  const SceneState({
    this.location = '未知',
    this.timeOfDay = '白天',
    this.weather = '晴朗',
  });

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

  Map<String, dynamic> toJson() => {
        'location': location,
        'timeOfDay': timeOfDay,
        'weather': weather,
      };

  @override
  String toString() => jsonEncode(toJson());
}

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
  '夜幕': '夜晚',
  '深夜': '深夜',
  '午夜': '午夜',
  '晚上': '晚上',
};

const _weatherKeywords = {
  '下雨': '下雨',
  '大雨': '下雨',
  '小雨': '下雨',
  '暴雨': '暴风雨',
  '暴风雨': '暴风雨',
  '下雪': '下雪',
  '雪': '下雪',
  '小雪': '下雪',
  '大雪': '下雪',
  '多云': '多云',
  '阴天': '阴天',
  '晴天': '晴朗',
  '晴朗': '晴朗',
  '雾': '雾天',
  '雾气': '雾天',
  '大风': '大风',
};

class SceneManager {
  SceneState _state;

  SceneManager() : _state = const SceneState();

  SceneManager.fromJson(String json) : _state = const SceneState() {
    try {
      final map = jsonDecode(json) as Map<String, dynamic>;
      _state = SceneState(
        location: map['location'] as String? ?? '未知',
        timeOfDay: map['timeOfDay'] as String? ?? '白天',
        weather: map['weather'] as String? ?? '晴朗',
      );
    } catch (_) {}
  }

  SceneState get sceneState => _state;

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

  List<String> detectLocations(String text) {
    final found = <String>[];
    for (final keyword in _locationKeywords.keys) {
      if (text.contains(keyword)) {
        found.add(_locationKeywords[keyword]!);
      }
    }
    return found;
  }

  String? detectTimeOfDay(String text) {
    for (final keyword in _timeKeywords.keys) {
      if (text.contains(keyword)) {
        return _timeKeywords[keyword];
      }
    }
    return null;
  }

  String? detectWeather(String text) {
    for (final keyword in _weatherKeywords.keys) {
      if (text.contains(keyword)) {
        return _weatherKeywords[keyword];
      }
    }
    return null;
  }

  void analyzeMessage(String content) {
    final locations = detectLocations(content);
    if (locations.isNotEmpty) {
      _state = _state.copyWith(location: locations.first);
    }
    final time = detectTimeOfDay(content);
    if (time != null) {
      _state = _state.copyWith(timeOfDay: time);
    }
    final weather = detectWeather(content);
    if (weather != null) {
      _state = _state.copyWith(weather: weather);
    }
  }

  String generateSceneDescription() {
    return '[当前场景] 地点：${_state.location} | 时间：${_state.timeOfDay} | 天气：${_state.weather}';
  }

  String toJson() => _state.toString();
}
