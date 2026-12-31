# AGENTS.md — StarHub

> **修改本项目前必读。**
> 定位：**轻量、原生、严格遵循 macOS Apple HIG 的星露谷物语（Stardew Valley）玩家向 Mod 管理器**。
> 设计原则：**给用户最简单的内容，把复杂度留给开发者。**

---

## 1. 项目概览

- **应用**：`StarHub.app`（SwiftUI，macOS 14+），源码在 `StarHub/`。
- **Bundle ID**：`com.jordanqd.StarHub`（旧版 `com.mrbabilo.StarHubFR` / `com.appleboiy.StarHubTH` 仅作 Keychain 与 UserDefaults 兼容迁移兜底）。
- **底层历史命名说明**：代码内部仅保留极少数兼容迁移兜底（如 `KeychainSecret` / `DefaultsMigration` / `AppSupport.legacyFolderName` 及待清理的 `companion/StarHubFR.Probe`），核心模块与类型已统一为 `StarHubCore`、`StarHubViewModel`、`StarHubApp`。
- **界面语言**：简体中文（`zh-Hans`）、英文（`en`）、法文（`fr`），默认以中文体验与 Apple HIG 原生表达为准。

### 文档目录（`docs/`）
- `docs/ROADMAP.md` — 当前中文产品边界与 HIG 重构路线图（唯一待办源）。
- `docs/CLEANUP_TODO.md` — 已砍掉功能（性能探针/基准测试、存档编辑器、应用内日志视图）残留的底层 Core 代码清理清单。
- `docs/ARCHITECTURE.md` — 应用架构总览。
- `docs/DOMAINE.md` — 星露谷 Mod / SMAPI / Nexus / 存档领域术语说明。
- `docs/SOURCES.md` — 外部数据源与解析契约（修改网络请求或外部格式解析器前必读）。
- `docs/SIGNING.md` — macOS 签名与公证说明。
- `docs/UPSTREAM_SYNC.md` — 上游同步记录。
- `docs/archive/` — 历史归档与上游审计文档（仅供查阅历史背景，不作为当前指令）。

---

## 2. 构建、测试与运行

```bash
# 快速编译（日常 UI 迭代默认只需跑这一条）
xcodebuild -project StarHub.xcodeproj -scheme StarHub build

# 里程碑 / 合并前完整校验
./run_tests.sh                           # 等价于 DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer swift test
python3 check_standards.py --report      # Swift 代码规范棘轮检查
python3 check_sources.py --offline       # 外部源契约检查（改动 API/URL/请求头时运行）
```

- **迭代效率**：日常 UI/交互微调只需跑 `xcodebuild` 验证编译通过即可，无需每次都跑耗时的全量 SPM 单测；里程碑提交或合入 `main` 前再跑 `./run_tests.sh`。
- **拉起应用**：构建成功后可直接通过 `open` 拉起 DerivedData 中的 `StarHub.app` 供用户验收。
- **环境注意**：始终使用 `python3`；跑 SPM 测试必须通过 `./run_tests.sh`（显式指定 `DEVELOPER_DIR`），避免误用 Command Line Tools 导致 `Testing` / Macro 报错。

---

## 3. 本地化规范（String Catalog + Apple HIG）

- **唯一数据源**：`assets/Localizable.xcstrings`（Xcode String Catalog）。不要创建或维护旧的 `assets/*.lproj/Localizable.strings`。
- **代码引用**：所有文案 key 统一在 `StarHub/Localization/L10n.swift` 中以 `static let` 声明，运行时通过 `localization.L(...)` 读取。
- **三语同步**：新增或修改任何界面文案时，必须在 `assets/Localizable.xcstrings` 中同步补齐 `zh-Hans`、`en`、`fr` 三种语言。
- **HIG 文案准则**：
  - 顶栏分段控件（Segmented Control）保持极短：中文优先 2–3 字（如 `概览 | 冲突 | 快捷键`、`安装备份 | 配置`），英文 1 词，**禁止在分段标签里塞 `(N)` 动态计数**。
  - 中文与英文均遵循 Apple macOS 系统术语习惯，自然简洁，避免机翻腔与冗长副标题。

---

## 4. 核心工程避坑规则（防崩溃 / 防丢数据）

修改核心逻辑时必须遵守以下经过实锤验证的底线：

1. **模组启停与磁盘路径**：
   - 停用模组通过同父目录原子重命名加点号前缀实现（如 `Mods/.CJBCheats`，SMAPI 会自动忽略）。
   - `ModItem.folderName` 是**逻辑名**（永不带点，用于注册表、方案、备份键）；**任何实际磁盘路径读写**必须使用 `physicalFolderName`。
2. **并发与主线程安全**：
   - ViewModel 与 Stores 均为 `@MainActor @Observable`（不使用 `@Published`），状态变更必须在主线程；**严禁在后台线程调用 `@MainActor` 方法**（仅运行时崩溃）。
   - `DispatchQueue.global().async` 闭包必须使用 `[weak self]`。
   - 扫描器共享缓存（`ModScanner.manifestCache` 等）必须受专用 `NSLock` 保护，防止 `scanMods()` 重入崩溃。
3. **文件与解析安全**：
   - 解析 `manifest.json` 必须使用 `.json5Allowed`（禁止 `.allowFragments`），且解析前先剥离 `/* ... */` 注释。
   - macOS `/tmp` → `/private/tmp` 软链陷阱：使用 `FileManager.enumerator` 做路径前缀裁剪前，必须先调用 `resolvingSymlinksInPath()`。
   - 调用子进程 `Process()` 始终设置 `en_US_POSIX` locale，避免系统语言影响输出解析。
   - 查找已有模组（`findExistingMod`）必须感知合集包并同时检查 `children`；`CodeEditorView` 中禁止强制解包。
4. **网络与存储约束**：
   - 所有 Nexus API 请求必须经由 `NexusRequestBuilder.makeRequest(...)` 且保持串行，遵守限流。
   - 所有 `UserDefaults` 键统一定义在 `StarHub/App/UDKey.swift`，禁止散落硬编码字符串。
   - **禁止继续膨胀 `StarHubViewModel`**：新功能与新状态必须放入独立 `Stores/` 或纯 `Models/` 类型。
   - 更新/覆盖已有模组时必须保留用户原有的 `config.json` 与翻译文件；从安装备份恢复后的模组默认处于停用状态。

---

## 5. UI 与 Apple HIG 设计规范

本项目追求**原生 macOS 应用质感**（参考 App Store、Finder、系统设置、Xcode），所有新界面与重构必须遵守：

- **优先使用系统原生容器与控件**：
  - 设置、概览、诊断、存储维护、详情表单统一使用 `Form().formStyle(.grouped)` + `LabeledContent` + `.toggleStyle(.switch)`。
  - 高密度数据浏览（模组、存档、方案、备份）统一使用原生 `Table`（支持列头排序、右键菜单、双点击/回车进入详情），不再维护冗余的网格卡片视图。
  - 空状态统一使用原生 `ContentUnavailableView`，弹窗使用原生 `.sheet` / `.confirmationDialog` / `.alert`（保证父窗口原生失活变暗与 `Esc` 关闭）。
- **克制自定义样式**：
  - 禁止新增 `BackToTopScrollView`、`PageHeader`、`StandardSection`、`IconTile`、`StateCard`、`.cardSurface()` 等历史自定义外壳；逐步清理存量遗留（见 `ROADMAP.md` `CL-2`）。
  - 避免滥用 `.pointingHandCursor()`（仅真正超链接使用）和软弃用的 `.foregroundColor()`（统一用 `.foregroundStyle()`）。
  - 横向滚动条在外接鼠标下若需隐藏，必须显式使用 `.scrollIndicators(.never)`。
- **导航与顶栏密度**：
  - 侧边栏保持精简，不放搜索栏；返回按钮（`<`）仅在二级详情页出现。
  - 顶栏 `.principal` 分段控件不超过 3 项，低频工具收进 `…` 菜单或按需 Sheet，窄窗口合理使用 `.visibilityPriority`。
  - 顶栏新增图标不要滥用 `.prominentToolbarAction()` 蓝色实心高亮。
- **本地原生参考库**：设计 macOS Toolbar、Sidebar、Table、Inspector、Settings 或 AppKit 桥接前，可参考 `/Users/jordan_qd/Developer/SwiftUI`（`Cork`、`CodeEdit`、`CotEditor`、`UTM`、`Swift-Craft-Launcher`）。

---

## 6. 开发者上下文与推荐 Skills

- **工作语言**：简体中文沟通；代码注释与提交信息清晰准确即可。
- **仓库**：本地路径 `/Users/jordan_qd/Developer/StarHub`，当前重构分支按需开发，仅在明确要求时 `git push`。
- **推荐按需使用的 Skills**：
  - **UI / Apple HIG 设计与审查**：`apple-design`、`swiftui-pro`、`xcode-official-skills`、`swiftui-patterns`、`liquid-glass`、`view-refactor`
  - **macOS AppKit / 窗口与构建调试**：`appkit-interop`、`window-management`、`build-run-debug`、`signing-entitlements`、`packaging-notarization`
  - **Swift 工程与测试**：`swift-concurrency-pro`、`swift-testing-pro`、`test-triage`
  - **GitHub 协作**：`github`（通过 `gh` CLI）
