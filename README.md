# 话本 (Huaben) — AI 叙事引擎移动端

> 一个会讲故事、懂情绪的 AI 角色扮演应用。全栈本地化，Flutter+Dart 实现。

<p align="center">
  <a href="https://github.com/Gityeyihong/Storytelling_Book_Move/releases"><img src="https://img.shields.io/badge/下载-APK%E5%AE%89%E8%A3%85%E5%8C%85-blue?style=for-the-badge" alt="Download APK"></a>
  <a href="https://github.com/Gityeyihong/Storytelling_Book_Move/releases/latest"><img src="https://img.shields.io/github/v/release/Gityeyihong/Storytelling_Book_Move?style=for-the-badge" alt="Latest Release"></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/License-MIT-green?style=for-the-badge" alt="License"></a>
</p>

## 下载安装

**[⬇️ 点击下载最新 APK](https://github.com/Gityeyihong/Storytelling_Book_Move/releases/latest)**

👉 进入 [Releases 页面](https://github.com/Gityeyihong/Storytelling_Book_Move/releases) → 展开 Assets → 下载 `app-debug.apk`

### 安装到手机

```bash
# MuMu模拟器
adb connect 127.0.0.1:7555    # 经典版
adb connect 127.0.0.1:16384   # MuMu 12
adb install app-debug.apk

# 或直接传APK到手机点击安装
```

---

## 目录

- [简介](#简介)
- [技术架构](#技术架构)
- [项目结构](#项目结构)
- [核心功能](#核心功能)
- [快速开始](#快速开始)
- [使用指南](#使用指南)
- [提示词引擎](#提示词引擎)
- [数据库模型](#数据库模型)
- [API 集成](#api-集成)
- [测试](#测试)
- [构建打包](#构建打包)
- [开源许可](#开源许可)

---

## 简介

**话本** 是一款运行在手机上的 AI 角色扮演应用。所有数据存储在本地 SQLite，AI 调用通过用户自备的 API Key 直连服务商，不经过任何中间服务器。

### 设计原则

| 原则 | 说明 |
|------|------|
| **本地优先** | SQLite 存储一切（对话、角色、世界书、设置），离线可用（AI调用除外） |
| **前后端合一** | 数据库操作、提示词拼接、API调用均在手机本地完成 |
| **TDD驱动** | 严格遵循测试驱动开发：先写测试 → 红 → 绿 → 重构 |
| **开源可移植** | 纯 Dart 实现，MIT 协议，任何开发者可自行构建安装 |

---

## 技术架构

```
┌─────────────────────────────────────────────┐
│                   UI 层                      │
│  ChatScreen │ CharacterScreen │ Settings     │
│  MessageBubble │ EmotionAvatar │ EmojiPicker │
├─────────────────────────────────────────────┤
│               状态管理层                      │
│  Riverpod (chatProvider, characterProvider,  │
│           themeProvider)                     │
├─────────────────────────────────────────────┤
│               业务逻辑层                      │
│  PromptService │ ApiService │ ChatRepository │
│  SceneManager │ EmotionTracker │ WorldBook   │
├─────────────────────────────────────────────┤
│               数据持久层                      │
│  drift/SQLite │ shared_preferences           │
│  flutter_secure_storage (API Key)            │
└─────────────────────────────────────────────┘
```

### 技术栈

| 类别 | 技术 | 版本 |
|------|------|------|
| 框架 | Flutter | ≥3.24 |
| 语言 | Dart | ≥3.4 |
| 状态管理 | Riverpod | 2.x |
| 数据库 | drift (SQLite) | 2.x |
| HTTP | dio | 5.x |
| 安全存储 | flutter_secure_storage | 9.x |
| 键值存储 | shared_preferences | 2.x |
| 代码生成 | build_runner / freezed / drift_dev | — |

---

## 项目结构

```
lib/
├── main.dart                          # 应用入口
├── app.dart                           # MaterialApp + 路由 + 底部导航
├── core/
│   ├── api/
│   │   ├── api_config.dart            # API端点/Key/模型配置管理
│   │   └── api_service.dart           # Dio SSE流式API调用服务
│   ├── database/
│   │   ├── database.dart              # drift数据库定义
│   │   ├── database.g.dart            # 生成代码
│   │   └── tables.dart                # 表结构定义
│   ├── logger/
│   │   └── app_logger.dart            # 应用日志系统
│   ├── prompt/
│   │   ├── scene_manager.dart         # 场景状态管理
│   │   ├── emotion_tracker.dart       # 情感/关系追踪
│   │   ├── world_entry_selector.dart  # 条件世界书筛选
│   │   ├── narrative_director.dart    # 叙事节奏控制
│   │   ├── template_builder.dart      # 六层提示词拼接
│   │   └── prompt_service.dart        # 提示词服务(对外接口)
│   ├── theme/
│   │   └── app_theme.dart             # 10种预设主题
│   ├── expression_map.dart            # 情绪→Emoji映射
│   └── utils.dart                     # 情绪标签解析等工具
├── features/
│   ├── chat/
│   │   ├── data/chat_repository.dart       # 对话/消息/世界书 CRUD
│   │   ├── presentation/
│   │   │   ├── conversation_list_screen.dart # 对话列表页
│   │   │   ├── chat_screen.dart            # 聊天界面
│   │   │   ├── message_bubble.dart         # 消息气泡(情感+思维链)
│   │   │   ├── emotion_avatar.dart         # 情绪Emoji组件
│   │   │   └── emoji_picker.dart           # 表情选择器
│   │   └── riverpod/chat_provider.dart     # 聊天状态管理
│   ├── characters/
│   │   ├── data/character_repository.dart  # 角色CRUD
│   │   ├── presentation/
│   │   │   └── character_screen.dart       # 角色创建向导+管理
│   │   └── riverpod/character_provider.dart # 角色状态管理
│   ├── settings/
│   │   └── presentation/
│   │       ├── settings_screen.dart        # 设置聚合页
│   │       ├── api_settings_screen.dart    # API配置页
│   │       ├── log_viewer_screen.dart      # 运行日志查看器
│   │       └── theme_selector_screen.dart  # 主题选择器
│   ├── world_book/
│   │   └── presentation/
│   │       └── world_book_screen.dart      # 世界书管理(角色内嵌)
│   └── debug/
│       └── debug_panel.dart                # 开发者调试面板
└── shared/
    ├── widgets/glass_container.dart        # 毛玻璃容器组件
    └── extensions/string_extensions.dart   # String扩展
```

---

## 核心功能

### 1. 动态叙事大脑

七层提示词注入系统，每层独立运作：

```
[基础规则]     → 情绪标签格式指令、对话规范
[角色人格]     → 从character.personality读取
[当前场景]     → 地点/时间/天气，自动从对话中检测
[心境]         → 关系好感度+信任值 → 自然语言描述
[最近发生的事] → 对话摘要(highlights)
[世界书]       → 条件触发(keyword/scene/always)的世界设定
[叙事节奏]     → introduction/development/climax/resolution
```

### 2. Emoji 情绪系统

- AI输出 `[情绪: 开心]` 标签 → 前端解析 → 显示对应Emoji（无外部图片依赖）
- 20种内置情绪映射（开心😊 悲伤😢 生气😡 …）
- 支持角色自定义表达式映射
- 气泡颜色根据情绪微调

### 3. 条件世界书

| 触发模式 | 说明 | 示例 |
|---------|------|------|
| keyword | 用户消息包含关键词时注入 | `{"keywords":["剑","武器"]}` |
| scene | 当前场景匹配时注入 | `{"location":"森林","timeOfDay":"夜晚"}` |
| always | 始终注入 | — |

### 4. 角色管理

- 三步创建向导：基础信息 → AI辅助生成 → 世界书
- AI自动生成：输入一句话描述，AI生成完整角色卡+世界书
- 每个角色独立世界书条目
- 头像Emoji、人格描述、自定义表情映射

### 5. 对话管理

- SQLite持久化，对话/消息不丢失
- 对话列表按角色分组
- 支持新建/删除/继续对话

### 6. 思维链支持

- DeepSeek-R1 `reasoning_content` / Qwen `thinking` 流式解析
- 思考过程可折叠面板展示（💡灯泡图标）

### 7. 主题系统

10种预设风格，底部快捷切换栏：
🐧QQ蓝 💚微信绿 🌸樱花粉 🌙暗夜紫 🌅暖阳橙
🌲森林绿 🌊海洋青 🌹玫瑰金 🖤纯黑 ☁️纯白

### 8. 日志系统

- 记录每次API请求(URL/Key掩码/模型)、响应状态、错误详情
- 超24小时/500条自动清理
- 可按级别筛选(错误/请求/响应/信息)
- 支持长按复制日志内容

---

## 快速开始

### 环境要求

- Flutter SDK ≥ 3.24
- Android Studio / Xcode
- Android SDK 35+ / iOS 15+

### 安装

```bash
# 克隆项目
git clone <repo-url> huaben
cd huaben

# 安装依赖
flutter pub get

# 生成代码
dart run build_runner build --delete-conflicting-outputs

# 运行
flutter run
```

### 构建APK

```bash
flutter build apk --debug
# APK输出: build/app/outputs/flutter-apk/app-debug.apk
```

---

## 使用指南

### 初次使用

```
1. 设置 → API连接 → 选择预设(DeepSeek/通义千问)
2. 填入API Key → 测试连接 → 保存
3. 角色 → 右上角+ → 创建角色(或AI生成)
4. 选中角色 → 对话 → 新建对话 → 开始聊天
```

### API配置

| 预设 | Endpoint | 模型 |
|------|----------|------|
| DeepSeek | `https://api.deepseek.com/v1/chat/completions` | deepseek-chat |
| 通义千问 | `https://dashscope.aliyuncs.com/compatible-mode/v1/chat/completions` | qwen-plus |
| OpenAI兼容 | `https://api.openai.com/v1/chat/completions` | gpt-4o-mini |

支持自定义 Endpoint，保存时自动补齐 `/v1/chat/completions` 路径。

### 角色创建

```
步骤1：基础信息
  - 名称（必填）
  - 人格描述（必填，越详细越生动）
  - 头像Emoji（可选）
  - 自定义情绪映射（可选JSON）

步骤2：AI辅助生成
  - 输入一句话描述 → 点击生成
  - AI自动填充名称、人格、头像、世界书

步骤3：世界书
  - 添加/编辑/删除世界观条目
  - 设置触发模式(关键词/场景/始终)
```

---

## 提示词引擎

### 完整示例

```
[基础规则]
你正在与用户进行一对一角色扮演对话。请完全沉浸在你的角色中...
每条回复的首行必须是情绪标签，格式为 [情绪: 标签]。
可用标签：开心、悲伤、生气、惊讶...

[角色人格]
温柔善良的少女，名叫小樱，住在樱花庄园。喜欢花朵和小动物。
说话轻声细语，内心却有着坚强的信念...

[当前场景]
地点：花园 | 时间：下午 | 天气：晴朗

[心境]
你们互相有好感，愿意进一步了解对方。

[最近发生的事]
你们刚刚一起种下了一棵樱花树。

[世界书]
- 花园中有一棵古老的樱花树，据说能实现恋人的愿望。
- 樱花庄园的秘密地下室里藏着一本魔法书。

[叙事节奏]
当前阶段：展开。逐步深入剧情，发展角色关系。

[用户消息]
这朵花真漂亮。
```

### 叙事阶段

| 阶段 | 触发条件 | 文风 |
|------|---------|------|
| introduction | 消息<5条 | 自然引入角色和世界观 |
| development | 消息≥5条 | 逐步深入，发展关系 |
| climax | 好感度≥50 且 消息≥15条 | 情感强烈，情节紧凑 |
| resolution | 好感度<-30 且 消息≥25条 | 收尾，解答悬念 |

---

## 数据库模型

### conversations
| 字段 | 类型 | 说明 |
|------|------|------|
| id | INTEGER PK | 自增主键 |
| title | TEXT | 对话标题("新对话") |
| character_id | INTEGER | 关联角色ID |
| scene_state | TEXT | 场景JSON |
| relationship_data | TEXT | 关系JSON |
| narrative_phase | TEXT | 叙事阶段 |
| highlights | TEXT | 对话摘要(可空) |
| created_at | DATETIME | 创建时间 |

### characters
| 字段 | 类型 | 说明 |
|------|------|------|
| id | INTEGER PK | 自增主键 |
| name | TEXT | 角色名称 |
| avatar | TEXT | 头像Emoji(可空) |
| personality | TEXT | 人格描述 |
| expression_map | TEXT | 自定义表情JSON(可空) |

### messages
| 字段 | 类型 | 说明 |
|------|------|------|
| id | INTEGER PK | 自增主键 |
| conversation_id | INTEGER | 关联对话ID |
| role | TEXT | user/assistant |
| content | TEXT | 消息内容(含情绪标签) |
| created_at | DATETIME | 创建时间 |

### world_entries
| 字段 | 类型 | 说明 |
|------|------|------|
| id | INTEGER PK | 自增主键 |
| character_id | INTEGER | 关联角色ID |
| key | TEXT | 条目名称 |
| content | TEXT | 条目内容 |
| trigger_mode | TEXT | keyword/scene/always |
| condition | TEXT | 触发条件JSON(可空) |
| active | BOOLEAN | 是否启用 |

---

## API 集成

### 支持的模型

| 模型类型 | 解析支持 |
|---------|---------|
| DeepSeek-V2/V3 | 标准流式 + reasoning_content |
| DeepSeek-R1 | 思维链(reasoning_content) |
| Qwen-Plus/Max | 标准流式 + thinking |
| OpenAI GPT-4o | 标准流式 |
| 任意OpenAI兼容API | 标准流式 |

### 流式解析流程

```
POST → SSE chunk → 提取data行 → JSON解析
├── thinking/reasoning_content → 思维链缓冲区
├── content → 情绪标签检测 → 分离[情绪: 标签]
└── [DONE] → 完成，保存到DB
```

### 错误处理

| HTTP状态 | 处理 |
|---------|------|
| 200 | 正常开始流式 |
| 401/403 | 提示检查API Key |
| 404 | 提示检查Endpoint路径 |
| 429 | 自动重试1次(延迟2秒) |
| 连接超时 | 自动重试1次(延迟1秒)，失败提示网络问题 |
| 流中断 | 保留已接收内容，保存到对话 |

---

## 测试

### 测试分层

```
test/
├── core/
│   ├── database/
│   │   └── database_test.dart         # 数据库CRUD测试
│   └── prompt/
│       ├── scene_manager_test.dart    # 场景检测测试
│       ├── emotion_tracker_test.dart  # 情感追踪测试
│       ├── world_entry_selector_test.dart # 世界书筛选测试
│       ├── narrative_director_test.dart   # 叙事阶段测试
│       ├── template_builder_test.dart     # 提示词拼接测试
│       └── expression_map_test.dart       # 表情映射测试
├── features/
│   └── chat/
│       ├── chat_screen_test.dart      # 聊天UI测试
│       ├── emotion_avatar_test.dart   # 情绪头像测试
│       └── message_bubble_test.dart   # 消息气泡测试
└── integration_test/
    └── chat_flow_test.dart            # 完整对话流集成测试
```

### 运行测试

```bash
# 所有单元测试
flutter test

# 特定测试文件
flutter test test/core/prompt/scene_manager_test.dart

# 集成测试
flutter test test/integration_test/chat_flow_test.dart
```

---

## 构建打包

### Android

```bash
# Debug APK
flutter build apk --debug

# Release APK (需要签名)
flutter build apk --release
```

输出: `build/app/outputs/flutter-apk/app-debug.apk`

安装到MuMu模拟器:
```bash
adb connect 127.0.0.1:7555    # MuMu经典版
adb connect 127.0.0.1:16384   # MuMu 12
adb install build/app/outputs/flutter-apk/app-debug.apk
```

### iOS

```bash
flutter build ios --debug
# 在Xcode中打开 ios/Runner.xcworkspace 继续
```

---

## 开源许可

MIT License

---

> 话本 — 每个人心中都有一个故事。让AI成为你的叙事伙伴。
