import 'package:flutter_test/flutter_test.dart';
import 'package:huaben/core/prompt/scene_manager.dart';

void main() {
  group('SceneManager', () {
    late SceneManager manager;

    setUp(() {
      manager = SceneManager();
    });

    group('场景状态初始化', () {
      test('默认场景状态', () {
        expect(manager.sceneState.location, '未知');
        expect(manager.sceneState.timeOfDay, '白天');
        expect(manager.sceneState.weather, '晴朗');
      });

      test('从 JSON 加载场景状态', () {
        const json =
            '{"location":"森林","timeOfDay":"夜晚","weather":"下雨"}';
        manager = SceneManager.fromJson(json);
        expect(manager.sceneState.location, '森林');
        expect(manager.sceneState.timeOfDay, '夜晚');
        expect(manager.sceneState.weather, '下雨');
      });

      test('从无效 JSON 加载使用默认值', () {
        manager = SceneManager.fromJson('invalid json');
        expect(manager.sceneState.location, '未知');
      });
    });

    group('场景更新与合并', () {
      test('部分更新场景', () {
        manager.updateScene(location: '酒馆');
        expect(manager.sceneState.location, '酒馆');
        expect(manager.sceneState.timeOfDay, '白天'); // unchanged
        expect(manager.sceneState.weather, '晴朗'); // unchanged
      });

      test('完全覆盖场景', () {
        manager.updateScene(
          location: '城堡',
          timeOfDay: '黄昏',
          weather: '多云',
        );
        expect(manager.sceneState.location, '城堡');
        expect(manager.sceneState.timeOfDay, '黄昏');
        expect(manager.sceneState.weather, '多云');
      });

      test('null 参数不更新对应字段', () {
        manager.updateScene(location: '海滩');
        manager.updateScene(timeOfDay: '夜晚');
        expect(manager.sceneState.location, '海滩');
        expect(manager.sceneState.timeOfDay, '夜晚');
        expect(manager.sceneState.weather, '晴朗');
        manager.updateScene(weather: '暴风雨');
        expect(manager.sceneState.weather, '暴风雨');
        expect(manager.sceneState.location, '海滩'); // unchanged
      });
    });

    group('关键词检测', () {
      test('检测地点关键词', () {
        final locations =
            manager.detectLocations('我们来到了一个热闹的酒馆门前。');
        expect(locations, contains('酒馆'));
      });

      test('检测多个地点关键词', () {
        final locations = manager.detectLocations(
          '穿过森林，我看到了一座古老的图书馆。',
        );
        expect(locations, contains('森林'));
        expect(locations, contains('图书馆'));
      });

      test('无地点时返回空列表', () {
        final locations = manager.detectLocations('你好，今天天气不错。');
        expect(locations, isEmpty);
      });

      test('检测时间关键词', () {
        final timeOfDay = manager.detectTimeOfDay('夜幕降临，星星开始闪烁。');
        expect(timeOfDay, '夜晚');
      });

      test('检测天气关键词', () {
        final weather = manager.detectWeather('外面下着倾盆大雨。');
        expect(weather, '下雨');
      });

      test('无天气关键词时返回 null', () {
        final weather = manager.detectWeather('今天心情很好。');
        expect(weather, isNull);
      });
    });

    group('场景描述生成', () {
      test('生成当前场景描述', () {
        manager.updateScene(location: '森林', timeOfDay: '夜晚', weather: '下雨');
        final description = manager.generateSceneDescription();
        expect(description, contains('地点'));
        expect(description, contains('森林'));
        expect(description, contains('时间'));
        expect(description, contains('夜晚'));
        expect(description, contains('天气'));
        expect(description, contains('下雨'));
      });

      test('默认场景描述', () {
        final description = manager.generateSceneDescription();
        expect(description, contains('未知'));
      });
    });

    group('场景消息分析', () {
      test('分析 AI 消息并自动更新场景', () {
        manager.analyzeMessage(
          '你们走进了一间温暖的茶馆，窗外飘着小雪。',
        );
        expect(manager.sceneState.location, '茶馆');
        expect(manager.sceneState.weather, '下雪');
      });

      test('分析消息不强制覆盖已有场景', () {
        manager.updateScene(location: '宫殿');
        manager.analyzeMessage('离开酒馆后，你来到了广场。');
        expect(manager.sceneState.location, '宫殿'); // 保持原场景
      });
    });

    group('序列化', () {
      test('导出场景状态为 JSON', () {
        manager.updateScene(location: '山谷', timeOfDay: '黎明');
        final json = manager.toJson();
        expect(json, contains('山谷'));
        expect(json, contains('黎明'));
      });

      test('JSON 往返一致', () {
        manager.updateScene(location: '码头', timeOfDay: '夜晚', weather: '雾天');
        final json = manager.toJson();
        final restored = SceneManager.fromJson(json);
        expect(restored.sceneState.location, '码头');
        expect(restored.sceneState.timeOfDay, '夜晚');
        expect(restored.sceneState.weather, '雾天');
      });
    });
  });
}
