/// 情绪表情组件。
///
/// 本文件实现 AI 角色情绪状态的可视化展示组件。
/// 通过 ExpressionMap 将中文情绪标签（如"开心"、"悲伤"）映射为对应的 emoji 表情符号。
///
/// 支持：
/// - 根据情绪字符串显示对应的 emoji 表情
/// - 点击时的弹性缩放动画反馈（1.0 -> 1.3 -> 1.0）
/// - 可选的 onTap 回调（如用于情绪统计或反馈）
///
/// 设计决策：
/// - 使用 AnimatedScale 实现平滑的点击动画，而非 AnimationController
/// - 通过 Timer 在 200ms 后恢复原始缩放，形成弹性回弹效果
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:huaben/core/expression_map.dart';

/// 情绪表情展示组件。
///
/// 接收一个中文情绪标签 [emotion]，通过 ExpressionMap 查询对应的 emoji。
/// 支持设置显示大小 [size] 和点击回调 [onTap]。
class EmotionAvatar extends StatefulWidget {
  /// 中文情绪标签，如 '开心'、'悲伤'、'平静' 等
  final String? emotion;

  /// 表情文本的字体大小（像素）
  final double size;

  /// 点击表情时的回调函数，传入当前情绪标签
  final void Function(String emotion)? onTap;

  const EmotionAvatar({
    super.key,
    this.emotion,
    this.size = 32.0,
    this.onTap,
  });

  @override
  State<EmotionAvatar> createState() => _EmotionAvatarState();
}

/// 情绪表情状态管理类。
///
/// 维护缩放动画的当前比例值 [_scale]。
class _EmotionAvatarState extends State<EmotionAvatar> {
  /// 表情映射服务，负责将中文情绪转换为 emoji
  final _expressionMap = ExpressionMap();

  /// 当前缩放比例，用于控制点击动画（1.0 为正常大小）
  double _scale = 1.0;

  /// 处理点击事件。
  ///
  /// 触发流程：
  /// 1. 调用外部传入的 onTap 回调（如果有）
  /// 2. 设置缩放为 1.3 倍（放大效果）
  /// 3. 200ms 后恢复为 1.0（回弹效果），形成弹性点击反馈
  void _handleTap() {
    if (widget.onTap != null && widget.emotion != null) {
      widget.onTap!(widget.emotion!);
    }
    setState(() {
      _scale = 1.3;
    });
    // 延时恢复：200ms 后还原缩放比例
    Timer(const Duration(milliseconds: 200), () {
      if (mounted) {
        setState(() {
          _scale = 1.0;
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    // 根据情绪标签查找对应的 emoji 表情字符
    final emoji = _expressionMap.getEmoji(widget.emotion ?? '');

    return GestureDetector(
      onTap: _handleTap,
      child: AnimatedScale(
        scale: _scale,
        duration: const Duration(milliseconds: 200),
        child: Text(
          emoji,
          style: TextStyle(fontSize: widget.size),
        ),
      ),
    );
  }
}
