# StarHub Roadmap（中文版）

> **最后更新**：2026-12-31
> **产品定位**：轻量、原生、符合 macOS Apple HIG 的星露谷物语（Stardew Valley）玩家向 Mod 管理器。
> **设计原则**：**给用户最简单的内容，把复杂度留给开发者。**
>
> *注：上游 StarHubFR（v1.10–v1.73）历史归档见 [`roadmap-archive.md`](roadmap-archive.md)。*

---

## 一、产品边界

- **核心保留**：首页、模组管理（列表）、发现、模组更新、模组翻译、模组方案、游戏存档（只读 + 备份恢复）、诊断（概览 / 冲突 / 快捷键 / 按需排查模组 / 系统 Console.app 日志）、模组备份与存储。
- **明确不做**：性能探针与基准测试实验室、深度存档编辑器（改属性/背包/箱子）、应用内原始日志浏览器、社区遥测后端。

---

## 二、UI / UX 与 Apple HIG 重构计划

### 阶段 A：快速交互与顶栏减负（低风险、立竿见影）
- [x] **MD-3：模组管理与游戏存档只保留列表视图**
  - 移除 `ModListView` 与 `SavesView` 的网格卡片模式及顶栏列表/网格切换控件，统一采用高密度原生 `Table`。
- [x] **MD-4：模组更新页卡片整卡点击进详情**
  - 在 `UpdatesView` 中，点击可用更新或最近更新卡片的「非更新日志 / 非操作按钮」区域，直接跳转对应模组详情页。
- [x] **MD-8：重整拥挤页面的顶栏导航与控件密度**
  - **模组备份**：将「可恢复的文件」合入安装备份筛选、「维护/存储」收进顶栏按钮或精简为 2 段 `安装 | 配置`，彻底解放顶栏与搜索框宽度。
  - **诊断**：3 段文案压到极短 2 字（`概览 | 冲突 | 快捷键`），低频动作归入 `…` 菜单，窄窗配置 `.visibilityPriority`。
  - **模组翻译**：随 `MD-5` 改为单页分栏后彻底移除顶栏分段（避免 `(N)` 计数挤占顶栏）。
- [x] **MD-9：游戏存档平铺表格 + 原生右侧 Inspector（方案 1）**
  - 将所有可玩存档（含复制/分支）放平为纯净一级 `Table`；选中任意存档在原生右侧 `.inspector` 面板直接展示该存档的备份历史（新建/恢复/创建分支/编辑备注/删除）与模组残留检查，顶栏配 `sidebar.trailing` 开关按钮，彻底取消空荡荡的存档二级详情页。
- [x] **MD-12：全局阻塞弹窗瘦身（成功反馈改轻提示 Toast）**
  - 将存档操作（复制/删除/分支/恢复/保存）、配置编辑器、批量清理与排查结束等 12+ 处无意义的 `showModal` 成功弹窗统一改为非阻塞 `showToast`；仅保留真正错误与危险操作的二次确认弹窗。

### 阶段 B：核心页面信息架构与 HIG 深度重构
- [x] **MD-1：模组详情页（`ModDetailView`）信息架构重排**
  - 废除 5 个平铺后台 Tab，改为「App Store 纯粹单页详情 + 按需次级入口」：
    - 默认仅展示 Hero（封面、标题、启用开关、配置、`…` 菜单）+ 异常驱动横幅（仅在有更新/缺前置/报错/冲突时浮现）+ 简介、截图、更新日志、基本信息。
    - 仅对含 `i18n` 的 Mod 显示翻译入口；「管理（分类 / Nexus ID / 笔记 / 方案独立配置）」与健康体检详情收进 `…` 菜单 Sheet。
- [x] **MD-2：模组详情页视觉统一与文件拆分**
  - 拆除旧版 `GroupBox` + 手动 `Divider()`、`.cardSurface()` 与渐变 `IconTile`，统一改用 `Form(.grouped)` + `LabeledContent` + `.toggleStyle(.switch)`；拆分 1500+ 行巨型视图并清除死代码。
- [x] **MD-5：模组翻译页（`TranslationsView`）合并为单页上下分栏**
  - 参考「模组更新」页，取消顶栏「待翻 | Nexus」标签切换，合并为同一滚动页内的两个分区（`待处理翻译` + `社区翻译更新`），并按 macOS HIG 统一卡片与列表样式。
- [x] **MD-13：单模组翻译编辑器（`ModTranslationPageView` / `TranslationDiffView`）HIG 重构**
  - 将页面内搜索框、筛选胶囊、导入批次与折叠按钮迁入原生窗口顶栏（`.searchable` + `.toolbar`）；
  - 用原生 `Table` / `List` 与底部 `.bar` 状态栏替换手绘表格头、长绿条与自定义分组折行，并修复残留的 `i18n/fr.json` 提示错位问题。
- [x] **MD-7：模组备份与存储页（`BackupsView` / `MaintenanceView`）重新规划 + 原生 Inspector**
  - 厘清安装备份、配置备份、可恢复文件与存储清理的职责边界，重点重构**模组废纸篓（Deleted-Mods Trash）**的交互与入口归属；
  - 为安装备份与配置备份引入原生右侧 `.inspector` 检查器（选中即查看备份原因、路径、体积、受保护文件提示及恢复/删除操作），解放主表格列宽。
- [x] **MD-10：模组方案（`ModProfilesView`）接入原生右侧 Inspector**
  - 取代原 `ProfileDiagnosticsView` 弹窗 Sheet：左侧保持纯净方案 `Table`，选中任意方案后在右侧原生 `.inspector` 面板实时展示方案内模组摘要、缺失/依赖诊断、方案独立配置与备注，并提供一键应用与编辑入口（顶栏配 `sidebar.trailing` 开关按钮）。
- [x] **MD-11：诊断 > 快捷键页（`KeybindKeyboardView` / `KeybindReportSection`）HIG 视觉翻新**
  - 保留自研 MacBook（ISO/ANSI）+ 鼠标 + 手柄键位冲突可视化，不引入第三方库；去除 `.cardSurface()`、`BackToTopScrollView` 与 `.checkbox`，改用原生 `Form(.grouped)` 容器、`.toggleStyle(.switch)` 开关与系统材质键帽风格，修正鼠标键位标签并居中底部状态栏。

### 阶段 C：全应用列表规范统一与遗留控件清零
- [x] **MD-6：全应用列表/表格页视觉与交互规范统一**
  - 统一 **模组管理**、**模组方案**、**游戏存档**、**模组备份** 的列字号/次要列色彩、Inspector 宽度（`270/310/400`）、居中底部状态条（5pt 垂直节奏 + `monospacedDigit`）、`Return` / `Esc` 键盘交互、表头排序与带 SF Symbol 图标的右键菜单规范。
- [x] **MD-14：全应用隐藏弹窗、次级分支与边缘状态的 Apple HIG 全面审查**
  - 已完成全应用 9 大核心页面及其所有次级弹窗（Sheet / Alert / Popover）、空状态与边缘流程的 HIG 全面审查与重构：
    - **模组翻译 & 单模组编辑器**、**模组备份 & 存储**、**模组方案**、**诊断页**（概览 / 冲突 / 快捷键 / 排查 / 隔离区 / 重命名 / 报告冲突）；
    - **主页**（全部成就弹窗）、**游戏存档**（复制 / 分支 / 备注 / 清理残留数据弹窗）、**设置与全局**（快捷键帮助、文件夹归档打包、应用更新日志、帮助窗口）、**模组管理**（分组命名、缺失依赖、清理旧文件、历史记录）、**发现页**（空态与筛选态全面迁至 `ContentUnavailableView`）、**模组更新**（移除 `BackToTopScrollView`）。
- [x] **CL-2：清除全项目遗留自定义控件与非原生模式**
  - 已全面清零全项目业务视图中的 `BackToTopScrollView`、`PageHeader`、`StandardSection`、`IconTile`、`StateCard` 与 `.cardSurface()` 调用（统一迁至 `Form(.grouped)`、`Table`、`ScrollView`、`GroupBox`、`ContentUnavailableView` 与系统背景）；
  - 已清理非超链接的 `.pointingHandCursor()`（移除 47 处）、多余 `.focusRing()`（移除 104 处）及全量软弃用 `.foregroundColor()`（替换 211 处为 `.foregroundStyle()`）。

---

## 三、技术债与底层瘦身

- [ ] **CL-1：清理已下线功能的底层 Core 代码与测试**
  - 分批删除性能探针/基准测试、存档编辑器、旧日志视图残留的 `Models/`、`Stores/`、`Package.swift` 目标、本地化键与单测（清单见 [`CLEANUP_TODO.md`](CLEANUP_TODO.md)）。
- [x] **CL-3：品牌与上游历史命名去耦（清理 `StarHubTH` / `StarHubFR` 残留）**
  - 已完成：`StarHubTHCore` → `StarHubCore`、`StarHubTHViewModel` → `StarHubViewModel`、`StarHubTHApp` → `StarHubApp`、`.github/ISSUE_TEMPLATE/` 模板、`AppSupport`（`~/Library/Application Support/StarHub`）及 `ModTrash`（`_StarHub_Trash`）。
- [ ] **F1：持续拆分 `StarHubViewModel.swift`（8100+ 行）**
  - 将残留业务逻辑逐步迁入 `Stores/` 与纯 `Models/`。
- [ ] **F7：优化模组翻译页首次打开性能**
  - 消除首开同步扫描阻塞，做到瞬开无卡顿。
- [ ] **I-T34：键盘导航与 VoiceOver 细节完善**
  - 补齐剩余页面的纯键盘焦点链路与无障碍标签。

---

## 四、中长期功能规划

- [ ] **E1-T1 / E1-T2：可分享的模组整合包 & 纯配置包**
  - 支持将配置方案的 Mod 清单（含版本 + 配置）或纯 `config.json` 打包导出与一键导入，方便星露谷联机同步。
- [ ] **E1-T3：存档绑定模组方案（Save ↔ Profile 映射）**
  - 在「游戏存档」表格中支持为每个存档关联一个已有「模组方案」（仅做绑定映射，不重复做模组开关界面），并提供「一键切换该方案并启动游戏」与方案不匹配提醒。
- [ ] **C4-T23：翻译编辑器未保存变更提示**
  - 切换或离开前清晰提示未保存的翻译修改。
- [ ] **E2-T3：正式打包与发行准备**
  - 统一应用截图、Developer ID 签名、Apple Notarization 公证与 GitHub Releases 发行说明。
