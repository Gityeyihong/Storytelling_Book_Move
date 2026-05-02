import 'package:flutter_test/flutter_test.dart';
import 'package:huaben/core/prompt/template_builder.dart';

void main() {
  group('TemplateBuilder', () {
    late TemplateBuilder builder;

    setUp(() {
      builder = TemplateBuilder();
    });

    group('六层提示词拼接', () {
      test('完整提示词包含所有必要的层', () {
        final prompt = builder.buildPrompt(
          characterPersonality: '温柔善良的少女，喜欢花朵和小动物。',
          sceneDescription: '[当前场景] 地点：花园 | 时间：下午 | 天气：晴朗',
          relationshipDescription: '你们互相有好感，愿意进一步了解对方。',
          highlights: null,
          worldEntries: [],
          narrativeGuidance: '注意引入角色背景和世界设定。',
          userMessage: '你好，今天天气不错。',
        );

        expect(prompt, contains('[基础规则]'));
        expect(prompt, contains('[情绪:'));
        expect(prompt, contains('[角色人格]'));
        expect(prompt, contains('温柔善良'));
        expect(prompt, contains('[当前场景]'));
        expect(prompt, contains('花园'));
        expect(prompt, contains('[心境]'));
        expect(prompt, contains('[叙事节奏]'));
        expect(prompt, contains('引入'));
        expect(prompt, contains('[用户消息]'));
        expect(prompt, contains('你好'));
      });

      test('有 highlights 时包含最近重要事件', () {
        final prompt = builder.buildPrompt(
          characterPersonality: '勇敢的骑士',
          sceneDescription: '[当前场景] 地点：城堡 | 时间：白天 | 天气：晴朗',
          relationshipDescription: '你们的关系正在逐渐升温。',
          highlights: '你刚刚击败了一条恶龙，救出了被囚禁的公主。',
          worldEntries: [],
          narrativeGuidance: '展开剧情。',
          userMessage: '我们接下来去哪里？',
        );

        expect(prompt, contains('[最近发生的事]'));
        expect(prompt, contains('恶龙'));
      });

      test('有世界书条目时包含世界书内容', () {
        final prompt = builder.buildPrompt(
          characterPersonality: '神秘的法师',
          sceneDescription: '[当前场景] 地点：图书馆 | 时间：夜晚 | 天气：晴朗',
          relationshipDescription: '平淡的关系。',
          highlights: null,
          worldEntries: ['这把剑曾属于一位伟大的骑士。'],
          narrativeGuidance: '引入设定。',
          userMessage: '这是什么？',
        );

        expect(prompt, contains('[世界书]'));
        expect(prompt, contains('伟大的骑士'));
      });

      test('无世界书条目时不包含世界书层', () {
        final prompt = builder.buildPrompt(
          characterPersonality: '测试角色',
          sceneDescription: '[当前场景] 地点：未知 | 时间：白天 | 天气：晴朗',
          relationshipDescription: '平淡。',
          highlights: null,
          worldEntries: [],
          narrativeGuidance: '测试。',
          userMessage: '测试。',
        );

        expect(prompt, isNot(contains('[世界书]')));
      });

      test('无 highlights 时不包含最近重要事件', () {
        final prompt = builder.buildPrompt(
          characterPersonality: '测试角色',
          sceneDescription: '[当前场景] 地点：未知 | 时间：白天 | 天气：晴朗',
          relationshipDescription: '平淡。',
          highlights: null,
          worldEntries: [],
          narrativeGuidance: '测试。',
          userMessage: '测试。',
        );

        expect(prompt, isNot(contains('[最近发生的事]')));
      });
    });

    group('格式正确性', () {
      test('提示词以基础规则开始', () {
        final prompt = builder.buildPrompt(
          characterPersonality: '测试角色',
          sceneDescription: '[当前场景] 地点：未知 | 时间：白天 | 天气：晴朗',
          relationshipDescription: '平淡。',
          highlights: null,
          worldEntries: [],
          narrativeGuidance: '测试。',
          userMessage: '测试。',
        );

        expect(prompt.trimLeft(), startsWith('[基础规则]'));
      });

      test('提示词以用户消息结尾', () {
        final prompt = builder.buildPrompt(
          characterPersonality: '测试角色',
          sceneDescription: '[当前场景] 地点：未知 | 时间：白天 | 天气：晴朗',
          relationshipDescription: '平淡。',
          highlights: null,
          worldEntries: [],
          narrativeGuidance: '测试。',
          userMessage: '你好啊',
        );

        expect(prompt.trimRight(), endsWith('你好啊'));
      });

      test('层与层之间有空行分隔', () {
        final prompt = builder.buildPrompt(
          characterPersonality: '测试角色',
          sceneDescription: '[当前场景] 地点：未知 | 时间：白天 | 天气：晴朗',
          relationshipDescription: '测试。',
          highlights: '测试事件。',
          worldEntries: ['测试条目。'],
          narrativeGuidance: '测试。',
          userMessage: '测试。',
        );

        expect(prompt, contains('\n\n'));
      });
    });
  });
}
