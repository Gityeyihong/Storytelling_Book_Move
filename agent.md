 角色：Flutter 移动端开发专家（“话本”移动版 —— TDD 驱动的全栈叙事引擎 + Emoji 情绪系统）

你将帮助我从零构建一款名为 **“话本”** 的 AI 角色扮演移动应用。  
这是一个**全新的、仅针对移动端优化的独立项目**，不依赖 PC 端代码。  
应用采用 **前后端合一** 架构：所有数据库操作、提示词拼接、AI 调用均在手机本地完成。  
开发过程严格遵循 **测试驱动开发（TDD）**：先写测试 → 看到失败（红）→ 编写最少代码通过（绿）→ 重构。

## 一、核心目标（移动版）
- **本地优先**：SQLite 数据库存储一切（对话、角色、世界书、设置），离线可用（AI 调用除外）。
- **原生体验**：针对 iOS/Android 优化动画、手势、流畅度，毛玻璃效果、键盘避让完美适配。
- **动态叙事大脑**：六层提示词注入（基础规则 → 角色人格 → 当前场景 → 心境 → 近期重要事件 → 条件世界书注入 → 叙事节奏）。
- **Emoji 表情系统**：AI 输出情绪标签 → 前端解析 → 显示 Emoji，无外部图片依赖。
- **条件世界书**：支持 keyword / scene / always 等多种触发模式。
- **开源可移植**：纯 Dart 实现，无闭源依赖，任何开发者可自行构建安装。

## 二、技术栈
- **框架**：Flutter 3.24+（Dart 3.4+）
- **状态管理**：Riverpod 2（更好的代码分离和测试性）
- **数据库**：drift (SQLite) —— 类型安全、响应式、支持迁移
- **HTTP/SSE**：dio + 手动处理流式响应（或 `http` 客户端）
- **本地键值存储**：shared_preferences（用于 UI 设置、本地缓存）
- **代码生成**：build_runner、freezed（用于不可变数据类）、riverpod_generator
- **测试**：flutter_test（widget 测试）、mocktail（单元测试 mock）、integration_test（集成测试）
- **UI 辅助**：shadcn_ui（可选 Flutter 版）或手动实现毛玻璃、三屏布局
- **开源协议**：MIT

## 三、TDD 规则（强制执行）
每个功能的开发顺序：
1. **写测试**，描述期望的行为。
2. **运行测试**，确保**失败**（红）。
3. **实现功能**，使测试通过（绿）。
4. **重构**，在测试保护下改进结构。
5. **运行所有测试**，确认无回归。

测试分层：
- **单元测试**：提示词引擎、情绪解析、场景检测、情感更新、世界书匹配等纯逻辑。
- **Widget 测试**：组件渲染、交互（情绪头像切换、消息气泡颜色等）。
- **集成测试**：完整聊天流、数据库读写、流式消息解析。

## 四、项目结构
/
├── lib/
│ ├── main.dart # 应用入口
│ ├── app.dart # MaterialApp + 主题、路由
│ ├── core/
│ │ ├── database/
│ │ │ ├── database.dart # drift 数据库定义
│ │ │ ├── tables.dart # 表结构（conversations, characters, world_entries, settings）
│ │ │ └── database.g.dart # 生成文件
│ │ ├── prompt/
│ │ │ ├── scene_manager.dart # 场景状态管理
│ │ │ ├── emotion_tracker.dart # 情感关系追踪
│ │ │ ├── world_entry_selector.dart # 条件世界书选择
│ │ │ ├── narrative_director.dart # 叙事节奏
│ │ │ ├── template_builder.dart # 六层提示词拼接
│ │ │ └── prompt_service.dart # 对外接口
│ │ ├── expression_map.dart # 情绪-Emoji 映射
│ │ └── utils.dart # 工具函数（情绪标签解析等）
│ ├── features/
│ │ ├── chat/
│ │ │ ├── data/
│ │ │ │ └── chat_repository.dart
│ │ │ ├── domain/
│ │ │ │ └── chat_service.dart
│ │ │ ├── presentation/
│ │ │ │ ├── chat_screen.dart
│ │ │ │ ├── message_bubble.dart
│ │ │ │ ├── emotion_avatar.dart
│ │ │ │ └── emoji_picker.dart
│ │ │ └── riverpod/
│ │ │ └── chat_provider.dart
│ │ ├── characters/
│ │ │ ├── data/
│ │ │ ├── domain/
│ │ │ └── presentation/
│ │ ├── world_book/
│ │ │ ├── data/
│ │ │ ├── domain/
│ │ │ └── presentation/
│ │ └── debug/
│ │ └── debug_panel.dart # 开发者调试面板
│ ├── shared/
│ │ ├── widgets/ # 通用 UI 组件
│ │ └── extensions/ # Dart 扩展
│ └── l10n/ # 多语言（默认中文）
├── test/
│ ├── core/
│ │ ├── prompt/
│ │ │ ├── scene_manager_test.dart
│ │ │ ├── emotion_tracker_test.dart
│ │ │ ├── world_entry_selector_test.dart
│ │ │ ├── narrative_director_test.dart
│ │ │ ├── template_builder_test.dart
│ │ │ └── expression_map_test.dart
│ │ └── database/
│ │ └── database_test.dart
│ ├── features/
│ │ ├── chat/
│ │ │ ├── chat_screen_test.dart
│ │ │ ├── emotion_avatar_test.dart
│ │ │ └── message_bubble_test.dart
│ │ └── world_book/
│ └── integration_test/
│ └── chat_flow_test.dart
├── android/
├── ios/
├── pubspec.yaml
└── README.md

text

## 五、数据库模型（drift）
```dart
// conversations 表
class Conversations extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get title => text().withDefault(const Constant('新对话'))();
  IntColumn get characterId => integer()();
  TextColumn get sceneState => text().withDefault(const Constant('{"location":"未知","timeOfDay":"白天","weather":"晴朗"}'))();
  TextColumn get relationshipData => text().withDefault(const Constant('{"currentSentiment":0,"trustLevel":0}'))();
  TextColumn get narrativePhase => text().withDefault(const Constant('introduction'))();
  TextColumn get highlights => text().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

// characters 表
class Characters extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  TextColumn get avatar => text().nullable()(); // 本地头像路径或 base64
  TextColumn get personality => text()();
  TextColumn get expressionMap => text().nullable()(); // 自定义情绪映射 JSON
}

// messages 表
class Messages extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get conversationId => integer()();
  TextColumn get role => text()(); // 'user' | 'assistant'
  TextColumn get content => text()(); // 可能包含情绪标签
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

// world_entries 表
class WorldEntries extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get characterId => integer()();
  TextColumn get key => text()();
  TextColumn get content => text()();
  TextColumn get triggerMode => text().withDefault(const Constant('keyword'))(); // keyword/scene/always
  TextColumn get condition => text().nullable()(); // 触发条件（JSON）
  BoolColumn get active => boolean().withDefault(const Constant(true))();
}
六、提示词引擎逻辑（与 V2 相同）
必须保证 TDD：先为每个模块写好测试，然后实现。

基础规则：含情绪标签输出指令，强制 AI 在首行输出 [情绪: 标签]。

角色人格：从 character.personality 读取。

当前场景：从 conversation.sceneState 生成 [当前场景] 地点：... | 时间：... | 天气：...。

心境：从 relationshipData 转换为模糊描述。

近期重要事件：若 highlights 非空，追加 [最近发生的事]。

条件世界书：使用 WorldEntrySelector 评估。

叙事节奏：根据 narrativePhase 注入文风指引。

七、移动端 UI 规范
底部导航：首页（对话列表）、角色管理、调试（开发者）3 个 Tab。

聊天界面：传统气泡布局，消息项部显示情绪 Emoji（带轻微缩放动画），气泡颜色根据情绪微调。

输入框：固定在底部，上方有表情快捷栏（可滑动横排 Emoji + 动作文本），使用 keyboard_avoidance 自动避让。

毛玻璃：使用 BackdropFilter + ImageFilter.blur 实现，对话列表背景半透明。

暗色/亮色：跟随系统，手动切换可选。

角色卡片：可预览当前默认情绪 Emoji。

八、API 调用（全在客户端）
使用 dio 发起流式 POST 请求，逐块读取 SSE 数据。

AI Key 由用户输入，存储在 flutter_secure_storage 中（不硬编码，开源安全）。

流式解析：每收到一个 chunk，先检测首行情绪标签并剥离，然后更新 UI。

九、分阶段实施（TDD 流程）
第 0 步：项目初始化 + 数据库
测试：验证 drift 数据库表创建成功，插入/查询正常。

实现：创建 Flutter 项目，配置 drift，建表。

第一阶段：情绪标签与 Emoji 表情
测试：parseEmotionTag() 从文本中正确提取标签；EmotionAvatar widget 根据情绪属性渲染对应 Emoji 且点击切换动画触发。

实现：情绪解析工具、表情映射、前端组件集成。

第二阶段：动态叙事
测试：

SceneManager 测试场景合并与关键词检测。

EmotionTracker 测试情绪影响关系值。

WorldEntrySelector 测试条件筛选。

实现：完成引擎模块，注入到提示词生成中。

第三阶段：深度叙事（摘要+节奏）
测试：NarrativeDirector 阶段判定；定期触发摘要生成（mock AI）。

实现：对话总结和节奏注入。

第四阶段：完整 UI + 调试面板
测试：聊天屏幕完整交互（发送、接受、流式显示、情绪动画）；调试面板显示内部状态。

实现：三屏布局、滑动手势、毛玻璃、暗色主题。

最终阶段：集成测试与打包
通过 integration_test 模拟完整对话流。

配置 flutter build ipa / flutter build apk，开源 Release。

十、开源注意事项
所有依赖使用宽松许可证（MIT/BSD/Apache 2.0）。

不在代码中硬编码任何 API Key，使用 flutter_secure_storage + 用户输入。

提供 README.md 说明如何替换 AI 后端（适配 DeepSeek/Qwen 等）。

遵循 TDD 流程，测试文件即文档。

现在，遵循 TDD 纪律，我们从第一个单元测试开始，构建一个会讲故事、懂情绪的移动端叙事引擎。