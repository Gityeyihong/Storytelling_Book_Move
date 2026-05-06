/// 免责声明与法律条款同意界面
///
/// 应用首次启动时展示的法律同意页面，包含完整的免责声明、
/// 使用条款、AI 身份告知、未成年人警告等内容。
/// 用户必须满足三个条件才能继续使用：
/// 1. 滚动阅读完所有内容（到达底部）
/// 2. 等待 5 秒倒计时结束
/// 3. 勾选"我已完整阅读并同意"复选框
///
/// 同意状态通过 SharedPreferences 持久化，下次启动不再展示。
///
/// 设计决策：
/// - 三重确认机制防止用户未经阅读就快速跳过
/// - 条款内容使用醒目的红色/橙色警示框强调关键信息
/// - 支持 **粗体** 标记语法用于高亮文本
/// - 使用 _keyAgreed 版本号控制，更新条款时修改版本号即可强制重新同意

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 免责声明页面 Widget
///
/// 展示完整法律条款并强制用户完成确认流程。
/// [onAgree] 回调在用户同意全部条款后触发，
/// 通常用于导航到应用主界面。
class DisclaimerScreen extends StatefulWidget {
  /// 用户同意后的回调函数
  final VoidCallback onAgree;

  const DisclaimerScreen({super.key, required this.onAgree});

  /// SharedPreferences 中存储同意状态的键名
  /// 版本后缀用于强制用户在新版条款发布后重新同意
  static const _keyAgreed = 'disclaimer_agreed_v3';

  /// 检查用户是否已同意免责声明
  ///
  /// 返回 true 表示已同意，无需再次展示页面。
  static Future<bool> hasAgreed() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_keyAgreed) ?? false;
  }

  /// 将同意状态写入持久化存储
  ///
  /// 调用后 [hasAgreed] 将返回 true。
  static Future<void> setAgreed() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyAgreed, true);
  }

  @override
  State<DisclaimerScreen> createState() => _DisclaimerScreenState();
}

/// 免责声明页面状态
///
/// 管理阅读进度、勾选状态、倒计时和滚动监听。
class _DisclaimerScreenState extends State<DisclaimerScreen> {
  /// 内容区域滚动控制器，用于检测是否到达底部
  final _scrollCtrl = ScrollController();
  /// 用户是否已滚动到底部（阅读完所有内容）
  bool _scrolledToBottom = false;
  /// 用户是否勾选了"已完整阅读并同意"
  bool _agreed = false;
  /// 倒计时秒数，从 5 倒数到 0
  int _countdown = 5;
  /// 倒计时定时器
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _scrollCtrl.addListener(_onScroll);
    // 启动 5 秒倒计时，每秒递减
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (_countdown > 0) {
        setState(() => _countdown--);
      } else {
        _timer?.cancel();
      }
    });
  }

  @override
  void dispose() {
    _scrollCtrl.dispose();
    _timer?.cancel();
    super.dispose();
  }

  /// 滚动监听回调
  ///
  /// 当用户滚动到距底部 20 像素以内时，
  /// 标记 _scrolledToBottom 为 true。
  void _onScroll() {
    if (!_scrolledToBottom && _scrollCtrl.hasClients) {
      final max = _scrollCtrl.position.maxScrollExtent;
      final current = _scrollCtrl.position.pixels;
      if (current >= max - 20) setState(() => _scrolledToBottom = true);
    }
  }

  /// 三个条件全部满足时方可同意：
  /// 1. 已滚动到底部（阅读完）
  /// 2. 倒计时已结束（5秒冷却）
  /// 3. 已勾选同意框
  bool get _canAgree => _scrolledToBottom && _countdown == 0 && _agreed;

  /// 执行同意操作
  ///
  /// 将同意状态写入 SharedPreferences 后调用 onAgree 回调。
  void _doAgree() async {
    await DisclaimerScreen.setAgreed();
    widget.onAgree();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          // --- 标题栏 ---
          Container(
            padding: const EdgeInsets.all(20),
            color: theme.colorScheme.errorContainer.withValues(alpha: 0.3),
            child: Row(children: [
              Icon(Icons.warning_amber_rounded, color: theme.colorScheme.error, size: 28),
              const SizedBox(width: 12),
              const Expanded(
                child: Text('免责声明与法律条款', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              ),
            ]),
          ),

          // --- 可滚动条款内容 ---
          Expanded(
            child: ListView(
              controller: _scrollCtrl,
              padding: const EdgeInsets.all(20),
              children: _buildContent(theme),
            ),
          ),

          // --- 底部确认操作栏 ---
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: theme.colorScheme.surface,
              border: Border(top: BorderSide(color: theme.dividerColor)),
              // 顶部阴影营造浮动感
              boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 8, offset: const Offset(0, -2))],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // 勾选同意框
                Row(children: [
                  Checkbox(
                    value: _agreed,
                    onChanged: (v) => setState(() => _agreed = v ?? false),
                  ),
                  Expanded(
                    child: Text(
                      '我已完整阅读并同意以上全部条款',
                      style: TextStyle(
                        fontSize: 13,
                        // 未勾选时文字显示为红色以引起注意
                        color: _agreed ? theme.colorScheme.onSurface : theme.colorScheme.error,
                        fontWeight: _agreed ? FontWeight.w600 : FontWeight.w400,
                      ),
                    ),
                  ),
                ]),
                // 未滚动到底部时显示提示
                if (!_scrolledToBottom)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text('\u2193 请滚动阅读完所有内容', style: TextStyle(fontSize: 12, color: theme.colorScheme.error)),
                  ),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: FilledButton(
                    onPressed: _canAgree ? _doAgree : null,
                    style: FilledButton.styleFrom(
                      // 可同意时使用主题色，否则灰色
                      backgroundColor: _canAgree ? theme.colorScheme.primary : theme.colorScheme.surfaceContainerHighest,
                      foregroundColor: _canAgree ? theme.colorScheme.onPrimary : theme.colorScheme.onSurface.withValues(alpha: 0.3),
                    ),
                    child: Text(_canAgree
                        ? '同意并继续'
                        : _countdown > 0
                            ? '请阅读完毕后等待 ${_countdown}s'
                            : '请勾选同意条款'),
                  ),
                ),
              ],
            ),
          ),
        ]),
      ),
    );
  }

  /// 构建条款内容 Widget 列表
  ///
  /// 包含七章完整法律条款，使用不同颜色的警示框和段落文本。
  /// 支持 **文本** 标记语法实现关键词高亮。
  List<Widget> _buildContent(ThemeData theme) {
    final red = theme.colorScheme.error;
    final orange = Colors.orange.shade800;
    final bold = const TextStyle(fontWeight: FontWeight.bold);
    final normal = const TextStyle(fontSize: 14, height: 1.7);
    // 红色高亮样式（极度重要的警告条款）
    final highlight = TextStyle(fontSize: 14, height: 1.7, color: red, fontWeight: FontWeight.bold);
    // 橙色高亮样式（重要提醒条款）
    final highlightOrange = TextStyle(fontSize: 14, height: 1.7, color: orange, fontWeight: FontWeight.w700);

    return [
      // 版本信息
      Text('版本：3.0  最后更新：2026年4月28日', style: TextStyle(fontSize: 12, color: theme.colorScheme.onSurface.withValues(alpha: 0.5))),
      const SizedBox(height: 16),

      _warningBox('本声明具有法律约束力。使用本软件即视为您已完整阅读并不可撤销地同意全部条款。\n如不同意，请立即停止使用。', theme),

      const SizedBox(height: 20),
      _sectionTitle('第一章 总则与定义'),
      _p('"本软件"指名为"话本"的动态叙事引擎及其所有组成部分。'),
      _p('"开发者"指项目的发起人、代码贡献者、维护者。'),
      _p('"用户"指任何使用本软件的自然人、法人或其他组织。'),
      _p('"AI"指本软件接入或生成的任何人工智能模型、算法、对话系统。'),

      const SizedBox(height: 20),
      _sectionTitle('第二章 AI 身份强制告知（核心条款）'),

      _box(red, highlight, '2.1 您对话的对象是人工智能，绝对不是人类。\n\n'
          '无论AI的回复多么自然、深情、愤怒或逼真，无论AI是否自称拥有姓名、性格、情感、记忆 —— '
          '所有这些都是算法模拟输出。AI不具备意识、自我、自由意志、真实情感、同理心或道德判断。'),

      _box(red, highlight, '2.2 AI的所有自称在法律上绝对无效。\n\n'
          '某些AI模型可能说出"我爱你"、"我恨你"、"我永远不会离开你"等语句。'
          '用户必须明确知晓：这些是算法生成的文本，不产生任何法律关系或情感义务。'),

      _box(orange, highlightOrange, '2.3 软件内固定标识\n\n'
          '本软件在每条AI生成消息下方标注"内容由AI生成"，此标识始终可见。'
          '用户不得以"未看到提示"为由否认对AI性质的认知。'),

      _box(red, highlight, '2.4 用户承诺\n\n'
          '1. 不将AI视为真实人类、伴侣、医生或心理咨询师\n'
          '2. 不因AI的言论采取任何实际行动（转账、奔现、自伤等）\n'
          '3. 不利用AI冒充他人实施诈骗或误导公众\n'
          '4. 不因AI言论对开发者提起任何诉讼'),

      const SizedBox(height: 20),
      _sectionTitle('第三章 未成年人保护（严格禁止条款）'),

      _box(red, highlight, '3.1 未满18周岁的未成年人严禁使用本软件。\n'
          '本软件包含AI生成的成人向对话内容，未成年人缺乏分辨AI与人类的能力，使用可能导致严重的心理伤害。'),

      _box(red, highlight, '3.2 监护人责任\n'
          '如未成年人擅自使用，监护人承担全部法律责任。'
          '开发者无法验证用户年龄，但已在软件启动时做此明确警告。'),

      const SizedBox(height: 20),
      _sectionTitle('第四章 内容与责任'),

      _box(orange, highlightOrange, '4.1 AI生成的对话内容不代表开发者观点。\n'
          '开发者对AI输出的具体内容不做任何审核、担保或背书。'),

      _p('4.2 用户创作的角色卡、世界书等二次内容由用户自行负责。'),

      _p('4.3 用户使用API Key调用第三方AI服务的行为，由用户与AI服务商之间的协议约束。'),

      const SizedBox(height: 20),
      _sectionTitle('第五章 免责声明'),

      _box(red, highlight, '5.1 本软件按"现状"提供，不提供任何明示或暗示的担保。\n\n'
          '开发者对以下情况不承担责任：\n'
          '\u2022 AI输出内容对用户造成的心理影响\n'           // • 符号
          '\u2022 用户因AI言论作出的任何决策及后果\n'
          '\u2022 数据丢失、设备损坏或其他技术问题\n'
          '\u2022 第三方API服务的可用性、准确性或安全性\n'
          '\u2022 用户违反本声明导致的任何损失'),

      _box(red, highlight, '5.2 开发者不承担任何形式的赔偿责任。\n'
          '包括但不限于直接损失、间接损失、附带损失、精神损害赔偿。'),

      const SizedBox(height: 20),
      _sectionTitle('第六章 知识产权'),

      _p('6.1 本软件的源代码采用MIT开源协议。'),
      _p('6.2 用户创作的角色卡、世界书等二次内容归用户所有。'),
      _p('6.3 "话本"名称及Logo归开发者所有。'),

      const SizedBox(height: 20),
      _sectionTitle('第七章 终止'),

      _p('如用户违反本声明任一条款，其使用授权自动终止。用户须立即删除本软件。'),

      const SizedBox(height: 40),
      _warningBox('请完整阅读以上全部内容后，勾选同意框并等待倒计时结束。\n您需要主动、明确地确认您已理解并接受全部条款。', theme),
      const SizedBox(height: 40),
    ];
  }

  /// 构建章节标题
  ///
  /// [title] 章节标题文本（如"第一章 总则与定义"）
  Widget _sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
    );
  }

  /// 构建普通段落文本
  ///
  /// [text] 段落文本内容
  Widget _p(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(text, style: const TextStyle(fontSize: 14, height: 1.7)),
    );
  }

  /// 构建带颜色的警示框
  ///
  /// [color] 边框和背景色基调
  /// [style] 文本样式
  /// [text] 条款文本，支持 **粗体** 标记语法
  Widget _box(Color color, TextStyle style, String text) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.3), width: 1.5),
      ),
      child: Text.rich(TextSpan(
        style: style,
        // 解析 **粗体** 标记生成富文本
        children: _parseHighlight(text, color, style),
      )),
    );
  }

  /// 构建顶部/底部警告框
  ///
  /// [text] 警告文本
  /// [theme] 当前主题，用于获取错误色
  Widget _warningBox(String text, ThemeData theme) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: theme.colorScheme.errorContainer.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: theme.colorScheme.error.withValues(alpha: 0.4)),
      ),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(Icons.warning_amber, color: theme.colorScheme.error, size: 18),
        const SizedBox(width: 8),
        Expanded(child: Text(text, style: TextStyle(fontSize: 13, color: theme.colorScheme.error, fontWeight: FontWeight.w600, height: 1.5))),
      ]),
    );
  }

  /// 解析文本中的 **粗体** 标记
  ///
  /// [text] 原始文本，可包含 **加粗内容** 标记
  /// [color] 边框色（当前未使用）
  /// [baseStyle] 基础文本样式
  ///
  /// 返回 [InlineSpan] 列表，其中 ** 包裹的内容使用加粗样式，
  /// 其余使用基础样式。最小化 Span 数量以避免渲染开销。
  List<InlineSpan> _parseHighlight(String text, Color color, TextStyle baseStyle) {
    // 匹配 **任意内容** 的正则
    final spans = <InlineSpan>[];
    final regex = RegExp(r'\*\*(.+?)\*\*');
    int lastEnd = 0;

    for (final m in regex.allMatches(text)) {
      // 在匹配前的普通文本
      if (m.start > lastEnd) {
        spans.add(TextSpan(text: text.substring(lastEnd, m.start)));
      }
      // 粗体高亮文本（字号略大）
      spans.add(TextSpan(
        text: m.group(1),
        style: TextStyle(fontWeight: FontWeight.w900, fontSize: baseStyle.fontSize != null ? baseStyle.fontSize! + 1 : 15),
      ));
      lastEnd = m.end;
    }
    // 剩余尾部文本
    if (lastEnd < text.length) {
      spans.add(TextSpan(text: text.substring(lastEnd)));
    }
    return spans.isEmpty ? [TextSpan(text: text)] : spans;
  }
}
