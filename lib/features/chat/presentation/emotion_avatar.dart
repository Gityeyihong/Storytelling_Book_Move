import 'dart:async';

import 'package:flutter/material.dart';
import 'package:huaben/core/expression_map.dart';

class EmotionAvatar extends StatefulWidget {
  final String? emotion;
  final double size;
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

class _EmotionAvatarState extends State<EmotionAvatar> {
  final _expressionMap = ExpressionMap();
  double _scale = 1.0;

  void _handleTap() {
    if (widget.onTap != null && widget.emotion != null) {
      widget.onTap!(widget.emotion!);
    }
    setState(() {
      _scale = 1.3;
    });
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
