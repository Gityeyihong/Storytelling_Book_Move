/// 世界书条目选择器
///
/// 负责根据触发条件筛选需要注入到 Prompt 中的世界书（WorldBook）条目。
/// 世界书是一组预设的世界观/背景设定条目，每条有独立的触发条件，
/// 仅在条件满足时才被选中并注入到 Prompt 中，以控制上下文长度。
///
/// 支持三种触发模式：
/// - always：始终触发，无条件注入
/// - keyword：关键词触发，当用户消息包含指定关键词时注入
/// - scene：场景触发，当当前场景状态匹配预设条件时注入
import 'dart:convert';
import 'package:huaben/core/database/tables.dart';
import 'package:huaben/core/database/database.dart';

/// 世界书条目选择器
///
/// 无状态工具类，通过 [selectEntries] 方法对世界书列表进行过滤。
///
/// 设计决策：
/// - 无状态设计：选择器本身不持有任何选择状态，每次调用独立判断
/// - 去重机制：使用 [seenIds] 集合防止同一条目被重复选中
/// - 仅选择 activate=true 的条目，支持动态启用/禁用
class WorldEntrySelector {
  /// 创建选择器实例
  WorldEntrySelector();

  /// 从世界书条目列表中筛选符合条件的条目
  ///
  /// [entries] - 所有可用的世界书条目列表
  /// [messageContent] - 用户当前消息内容，用于关键词匹配
  /// [sceneData] - 当前场景数据 Map，包含 location、timeOfDay、weather 等键
  ///
  /// 返回：满足触发条件且未重复的世界书条目列表
  ///
  /// 筛选流程：
  /// 1. 跳过非激活状态（active=false）的条目
  /// 2. 根据 triggerMode 判断触发条件是否满足
  /// 3. 去重：同一 ID 的条目只保留一次
  List<WorldEntry> selectEntries(
    List<WorldEntry> entries, {
    required String messageContent,
    required Map<String, String> sceneData,
  }) {
    final results = <WorldEntry>[];
    final seenIds = <int>{}; // 已选条目 ID 集合，用于去重

    for (final entry in entries) {
      // 跳过非激活状态的条目（支持动态启用/禁用世界书配置）
      if (!entry.active) continue;

      bool shouldInclude = false;

      // 根据触发模式判断是否应该包含此条目
      switch (entry.triggerMode) {
        case 'always':
          // 始终触发模式：无条件包含
          shouldInclude = true;
          break;

        case 'keyword':
          // 关键词触发模式：检查用户消息是否包含指定关键词
          shouldInclude = _evaluateKeyword(entry, messageContent);
          break;

        case 'scene':
          // 场景触发模式：检查当前场景是否匹配预设条件
          shouldInclude = _evaluateScene(entry, sceneData);
          break;
      }

      // 去重检查：同一条目不重复添加到结果中
      if (shouldInclude && !seenIds.contains(entry.id)) {
        results.add(entry);
        seenIds.add(entry.id);
      }
    }

    return results;
  }

  /// 评估关键词触发条件
  ///
  /// [entry] - 待评估的世界书条目
  /// [messageContent] - 用户当前消息内容
  ///
  /// 返回 true 当用户消息包含 condition JSON 中 keywords 列表的任意关键词。
  ///
  /// condition JSON 格式示例：
  /// {"keywords": ["魔法", "咒语", "法术"]}
  ///
  /// 实现细节：
  /// - condition 字段存储为 JSON 字符串，运行时解析
  /// - 关键词匹配使用 contains 子串匹配，支持部分匹配
  /// - 任意一个关键词匹配即返回 true（OR 逻辑）
  bool _evaluateKeyword(WorldEntry entry, String messageContent) {
    // 条件为空或消息为空时无法匹配
    if (entry.condition == null || messageContent.isEmpty) return false;
    try {
      final condition = jsonDecode(entry.condition!) as Map<String, dynamic>;
      // 提取 keywords 数组，确保每个元素转为 String 类型
      final keywords = (condition['keywords'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          [];
      // 遍历关键词列表，找到第一个匹配即返回
      for (final keyword in keywords) {
        if (messageContent.contains(keyword)) {
          return true;
        }
      }
    } catch (_) {
      // JSON 解析失败时优雅降级，视为不匹配
    }
    return false;
  }

  /// 评估场景触发条件
  ///
  /// [entry] - 待评估的世界书条目
  /// [sceneData] - 当前场景数据 Map
  ///
  /// 返回 true 当所有 condition 中的场景字段都与当前场景匹配。
  ///
  /// condition JSON 格式示例：
  /// {"location": "森林", "timeOfDay": "夜晚"}
  ///
  /// 实现细节：
  /// - 需要 condition 中的所有字段都匹配才返回 true（AND 逻辑）
  /// - 比较时使用精确字符串匹配
  /// - 空 condition 不触发（返回 false）
  bool _evaluateScene(WorldEntry entry, Map<String, String> sceneData) {
    if (entry.condition == null) return false;
    try {
      final condition = jsonDecode(entry.condition!) as Map<String, dynamic>;
      // 遍历 condition 中的所有字段，全部匹配才通过
      for (final key in condition.keys) {
        final expected = condition[key]?.toString() ?? '';
        final actual = sceneData[key] ?? '';
        // 任意字段不匹配立即返回 false
        if (expected != actual) {
          return false;
        }
      }
      // 所有字段均匹配，且条件不为空时才返回 true
      return condition.isNotEmpty;
    } catch (_) {
      // JSON 解析失败时优雅降级
    }
    return false;
  }
}
