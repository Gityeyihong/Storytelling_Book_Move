/// 表情选择器组件。
///
/// 本文件实现聊天输入栏上方的表情和动作选择面板。
/// 包含两层内容：
/// - 上层：常用 emoji 表情符号（横向滚动列表）
/// - 下层：角色动作描述快捷输入（横向滚动列表）
///
/// 用户点击任意项后，通过 [onEmojiSelected] 回调将对应文本插入到输入框中。
/// emoji 直接插入原始字符，动作描述以 `*动作*` 格式插入（Markdown 斜体）。
///
/// 设计决策：
/// - 使用 StatelessWidget，所有状态由父组件管理
/// - 固定高度 160px，上层约 124px、下层 36px
/// - emoji 列表包含 20 个常用表情，动作列表包含 8 个常见描述
library;

import 'package:flutter/material.dart';

/// 表情和动作选择器面板。
///
/// 浮动在输入栏上方，提供快捷的表情和角色动作插入功能。
/// 通过 [onEmojiSelected] 回调通知父组件选中的文本。
class EmojiPicker extends StatelessWidget {
  /// 选中表情或动作后的回调函数。
  ///
  /// [emoji]：被选中的 emoji 字符或带星号的动作文本（如 "*微笑*"）
  final void Function(String emoji) onEmojiSelected;

  const EmojiPicker({super.key, required this.onEmojiSelected});

  /// 常用 emoji 表情列表，共 20 个
  static const _emojis = [
    '😊', '😢', '😡', '😲', '😨', '🤢', '😍', '😌',
    '🤩', '😞', '😏', '😳', '🤔', '😑', '😫', '😰',
    '😤', '🫂', '🥹', '🧐',
  ];

  /// 角色动作描述列表，共 8 个。
  ///
  /// 选中后会以 `*动作*` 格式插入，在消息中渲染为斜体动作描述。
  static const _actions = [
    '微笑', '叹息', '皱眉', '睁大眼睛',
    '点头', '摇头', '挥手', '走近',
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 160,
      decoration: BoxDecoration(
        color: Theme.of(context)
            .colorScheme
            .surfaceContainerHighest
            .withValues(alpha: 0.8),
        border: Border(
          // 顶部边框作为与输入栏的分隔线
          top: BorderSide(
            color: Theme.of(context).dividerColor.withValues(alpha: 0.2),
          ),
        ),
      ),
      child: Column(
        children: [
          // 上层：emoji 表情横向滚动列表
          Expanded(
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              itemCount: _emojis.length,
              itemBuilder: (context, index) {
                return GestureDetector(
                  onTap: () => onEmojiSelected(_emojis[index]),
                  child: Container(
                    width: 44,
                    height: 44,
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    decoration: BoxDecoration(
                      color: Theme.of(context)
                          .colorScheme
                          .surface
                          .withValues(alpha: 0.8),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      _emojis[index],
                      style: const TextStyle(fontSize: 24),
                    ),
                  ),
                );
              },
            ),
          ),
          // 下层：角色动作描述横向滚动列表
          SizedBox(
            height: 36,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              itemCount: _actions.length,
              itemBuilder: (context, index) {
                return GestureDetector(
                  // 动作以 *动作* 格式插入，支持 Markdown 斜体渲染
                  onTap: () => onEmojiSelected('*${_actions[index]}*'),
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      // 使用第二容器色以区别于 emoji 按钮
                      color: Theme.of(context)
                          .colorScheme
                          .secondaryContainer
                          .withValues(alpha: 0.5),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(
                      _actions[index],
                      style: TextStyle(
                        fontSize: 12,
                        color:
                            Theme.of(context).colorScheme.onSecondaryContainer,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
