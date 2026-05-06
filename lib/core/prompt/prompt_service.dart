/// Prompt 服务（门面模式）
///
/// 作为提示词系统的顶层入口，整合所有子模块协调工作，
/// 对外提供统一的 [buildPrompt] 接口。
///
/// 编排流程：
/// 1. NarrativeDirector 评估当前叙事阶段
/// 2. SceneManager 生成场景描述
/// 3. EmotionTracker 生成关系描述
/// 4. NarrativeDirector 生成叙事指导
/// 5. WorldEntrySelector 筛选匹配的世界书条目
/// 6. TemplateBuilder 将以上所有信息组装为完整 Prompt
///
/// 设计模式：
/// - 门面模式（Facade）：隐藏内部 6 个子系统的复杂性，提供简洁接口
/// - 依赖注入：所有子模块通过构造函数注入，便于测试和替换
import 'package:huaben/core/database/database.dart';
import 'scene_manager.dart';
import 'emotion_tracker.dart';
import 'world_entry_selector.dart';
import 'narrative_director.dart';
import 'template_builder.dart';

/// Prompt 服务
///
/// 门面类，不包含业务逻辑，仅负责编排各子模块的调用顺序和数据传递。
///
/// 依赖的五个子模块：
/// - [sceneManager]：场景状态管理与检测
/// - [emotionTracker]：情感与信任关系追踪
/// - [worldEntrySelector]：世界书条目筛选
/// - [narrativeDirector]：叙事阶段控制
/// - [templateBuilder]：Prompt 模板组装
class PromptService {
  /// 场景管理器，负责地点/时间/天气的检测与追踪
  final SceneManager sceneManager;

  /// 情感追踪器，负责累计情感值和信任等级的管理
  final EmotionTracker emotionTracker;

  /// 世界书条目选择器，负责根据触发条件筛选世界书内容
  final WorldEntrySelector worldEntrySelector;

  /// 叙事导演，负责叙事阶段的评估与推进
  final NarrativeDirector narrativeDirector;

  /// 模板构建器，负责将各组件输出组装为完整 Prompt
  final TemplateBuilder templateBuilder;

  /// 创建 Prompt 服务实例
  ///
  /// 所有参数均为可选，未提供时使用默认实例。
  /// 这种设计支持两种使用场景：
  /// 1. 生产环境：无需传参，使用默认子模块实例
  /// 2. 测试环境：可注入 Mock 实例进行单元测试
  ///
  /// [sceneManager] - 场景管理器实例
  /// [emotionTracker] - 情感追踪器实例
  /// [worldEntrySelector] - 世界书选择器实例
  /// [narrativeDirector] - 叙事导演实例
  /// [templateBuilder] - 模板构建器实例
  PromptService({
    SceneManager? sceneManager,
    EmotionTracker? emotionTracker,
    WorldEntrySelector? worldEntrySelector,
    NarrativeDirector? narrativeDirector,
    TemplateBuilder? templateBuilder,
  })  : sceneManager = sceneManager ?? SceneManager(),
        emotionTracker = emotionTracker ?? EmotionTracker(),
        worldEntrySelector = worldEntrySelector ?? WorldEntrySelector(),
        narrativeDirector = narrativeDirector ?? NarrativeDirector(),
        templateBuilder = templateBuilder ?? TemplateBuilder();

  /// 构建完整的 LLM Prompt
  ///
  /// 编排所有子模块，按顺序收集上下文信息并组装为完整 Prompt。
  ///
  /// [characterPersonality] - 角色的性格设定描述文本
  /// [worldEntries] - 所有可用的世界书条目（内部会筛选匹配项）
  /// [highlights] - 近期重要事件摘要，可选
  /// [userMessage] - 用户当前输入的消息文本
  ///
  /// 返回：组装完成的完整 Prompt 字符串，可直接发送给 LLM
  ///
  /// 处理流程：
  /// 1. 评估叙事阶段（基于情感和信任数据）
  /// 2. 收集场景描述、关系描述、叙事指导
  /// 3. 筛选匹配的世界书条目
  /// 4. 调用模板构建器组装最终 Prompt
  String buildPrompt({
    required String characterPersonality,
    required List<WorldEntry> worldEntries,
    String? highlights,
    required String userMessage,
  }) {
    // 步骤1：评估并推进叙事阶段
    // 注意：当前 messageCount 传入 0，意味着阶段评估基于情感/信任而非轮次
    // 实际的轮次计数应在调用层维护并通过某种方式传递到此方法
    narrativeDirector.evaluatePhase(
      messageCount: 0,
      sentiment: emotionTracker.currentSentiment,
      trustLevel: emotionTracker.trustLevel,
    );

    // 步骤2：从子模块收集上下文信息
    final sceneDescription = sceneManager.generateSceneDescription();
    final relationshipDescription =
        emotionTracker.generateRelationshipDescription();
    final narrativeGuidance = narrativeDirector.generateNarrativeGuidance();

    // 步骤3：筛选与当前情境匹配的世界书条目
    // 将场景状态数据以 Map 形式传递给选择器
    final selectedEntries = worldEntrySelector.selectEntries(
      worldEntries,
      messageContent: userMessage,
      sceneData: {
        'location': sceneManager.sceneState.location,
        'timeOfDay': sceneManager.sceneState.timeOfDay,
        'weather': sceneManager.sceneState.weather,
      },
    );

    // 步骤4：提取世界书条目内容（仅保留文本内容，丢弃元数据）
    final entryContents =
        selectedEntries.map((e) => e.content).toList();

    // 步骤5：委托模板构建器组装最终 Prompt
    return templateBuilder.buildPrompt(
      characterPersonality: characterPersonality,
      sceneDescription: sceneDescription,
      relationshipDescription: relationshipDescription,
      highlights: highlights,
      worldEntries: entryContents,
      narrativeGuidance: narrativeGuidance,
      userMessage: userMessage,
    );
  }
}
