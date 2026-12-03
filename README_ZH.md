<p align="center">
  <img src="assets/starhub_banner.jpg" alt="StarHub Banner">
</p>

<p align="center">
  <a href="README.md">English</a> · <strong>简体中文</strong> · <a href="README_FR.md">Français</a>
</p>

<p align="center">
  <a href="https://swift.org"><img src="https://img.shields.io/badge/Swift-F05138?logo=swift&logoColor=white" alt="Swift"></a>
  <a href="https://developer.apple.com/xcode/swiftui/"><img src="https://img.shields.io/badge/SwiftUI-0288D1?logo=swift&logoColor=white" alt="SwiftUI"></a>
  <a href="#"><img src="https://img.shields.io/badge/平台-macOS%2014%2B-000000?logo=apple&logoColor=white" alt="macOS 14+"></a>
  <a href="https://github.com/JordanQD/StarHub/releases/latest"><img src="https://img.shields.io/github/v/release/JordanQD/StarHub?label=版本&color=2ea44f" alt="版本"></a>
  <a href="https://www.stardewvalley.net"><img src="https://img.shields.io/badge/Stardew%20Valley-1.6-5BA04E" alt="Stardew Valley 1.6"></a>
  <a href="https://smapi.io"><img src="https://img.shields.io/badge/SMAPI-4.x-6A5ACD" alt="SMAPI 4.x"></a>
  <a href="#"><img src="https://img.shields.io/badge/语言-EN%20%7C%20简中%20%7C%20FR-0055A4" alt="英语、简体中文、法语"></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/协议-MIT-yellow" alt="MIT 协议"></a>
</p>

> [!IMPORTANT]
> **macOS HIG 持续改造中**：本项目目前仍有不少界面尚未完全按照 Apple 人机界面指南（HIG）重新设计。如果你发现任何不够原生、排版奇怪或交互别扭的地方，非常欢迎[提交 Issue](https://github.com/JordanQD/StarHub/issues) 指出，或直接提交 PR 一起改进！

> [!NOTE]
> **StarHub** 是一款遵循 Apple macOS 人机界面指南（HIG）重新设计的原生星露谷物语模组管理器，支持多语言模组翻译与本地原生体验。
>
> 本项目基于 **mrbabilo** 的 [StarHubFR](https://github.com/mrbabilo/StarHubFR) 与 **AppleBoiy** 的原版 [StarHubTH](https://github.com/AppleBoiy/StarHubTH) 持续演进。

**StarHub 是专为 macOS（14+）打造的原生 SwiftUI 星露谷物语模组管理器，提供简体中文、英语和法语界面。**
无需频繁切换访达或终端，即可轻松完成模组安装、管理、配置、翻译与故障排查，面对数百个大型模组也能流畅运行。

用户指南：[简体中文指南](assets/zh-Hans.lproj/Guide.md) · [English Guide](assets/en.lproj/Guide.md) · [Guide français](assets/fr.lproj/Guide.md)

## 核心功能

### 🏠 原生主页与成就墙
*   **秒开直达主界面**：无阻塞启动加载页，打开即用。
*   **游戏概览与一键启动**：支持通过 SMAPI 或原版快速启动（`⌘R`），集中查看模组数量、更新与提醒。
*   **星露谷 1.6 成就墙**：直接读取本地存档 XML，原生展示已解锁与未解锁成就。

| 主页与成就墙 | Apple「游戏」集成 |
| :---: | :---: |
| <img src="screenshots/home.jpg" width="420" alt="主页"> | <img src="screenshots/app-detail.png" width="420" alt="Apple 游戏"> |

### 🧭 发现页与统一模组详情
*   **macOS App Store 风格统一详情页**：在线 Nexus 模组与本地已安装模组共享统一详情布局，包含头图、指标条、更新日志、可放大截图画廊、兼容性与语言信息以及相关推荐。
*   **语言自适应精选**：除热门与最近更新外，语言精选分区会根据你在设置中选择的翻译目标语言动态展示对应语言模组（如中文精选、日语精选、法语精选等）。
*   **免密钥更新检测**：通过 [smapi.io](https://smapi.io/) 检测模组更新，可选配置 Nexus API 密钥以支持直连下载与 `nxm://` 协议唤醒。

| 发现页 | 模组详情 — 概述 |
| :---: | :---: |
| <img src="screenshots/discover.jpg" width="420" alt="发现页"> | <img src="screenshots/mod-detail-overview.jpg" width="420" alt="模组详情 概述"> |

| 模组详情 — 运行状况 | 模组详情 — 管理 |
| :---: | :---: |
| <img src="screenshots/mod-detail-health.jpg" width="420" alt="模组详情 运行状况"> | <img src="screenshots/mod-detail-manage.jpg" width="420" alt="模组详情 管理"> |

### 📦 模组管理、方案、更新与备份
*   **访达风格原生表格**：模组管理、模组方案、模组备份与隔离区统一采用原生 `Table`，支持顶栏搜索（`⌘F`）、排序与右键菜单。
*   **拖放安装**：支持 `.zip`、`.7z`、`.rar` 压缩包，自动识别单模组或整合包，检查依赖与冲突，并在更新覆盖时保留已有的 `config.json` 与翻译文件。
*   **无损启用/停用**：采用 SMAPI 原生 `.文件夹名` 规则实现原子级开关，无需跨目录移动文件。
*   **模组方案与历史记录**：一键切换不同模组组合，启用前可预览变更与诊断详情，随时回滚至历史快照。
*   **备份与维护**：覆盖或修改前自动备份，还原配置前支持差异对比，支持一键清理磁盘空间。

| 模组方案 | 模组更新 |
| :---: | :---: |
| <img src="screenshots/profiles.jpg" width="420" alt="模组方案"> | <img src="screenshots/updates.jpg" width="420" alt="模组更新"> |

| 模组备份 — 安装备份 | 模组备份 — 配置备份 |
| :---: | :---: |
| <img src="screenshots/backups-installs.jpg" width="420" alt="模组备份"> | <img src="screenshots/backups-configs.jpg" width="420" alt="模组备份 配置"> |

| 模组备份 — 可恢复文件 | 维护 |
| :---: | :---: |
| <img src="screenshots/backups-files.jpg" width="420" alt="模组备份 可恢复文件"> | <img src="screenshots/maintenance.jpg" width="420" alt="维护"> |

### 🌐 多语言模组翻译
*   **可配置翻译目标语言**：在设置中自由选择目标语言（自动跟随系统、简体中文、法语、日语、韩语、德语、西班牙语、葡萄牙语、俄语、意大利语、土耳其语、匈牙利语）。
*   **内置逐键翻译编辑器**：原文与译文左右对照，自动保护游戏占位符标记，避免破坏变量格式。
*   **本地 AI 与可选 DeepL 辅助**：自动检测本机 Ollama / LM Studio，并提取游戏官方术语表辅助翻译；数据默认不离开本机，也可按需启用 DeepL 备用。

| 模组翻译 | 模组详情 — 翻译 |
| :---: | :---: |
| <img src="screenshots/translations.jpg" width="420" alt="模组翻译"> | <img src="screenshots/mod-detail-translation.jpg" width="420" alt="模组详情 翻译"> |

<p align="center">
  <img src="screenshots/settings-translation.jpg" width="560" alt="设置 — 翻译与 AI">
</p>

### ⚙️ 原生模组设置与存档工具
*   **macOS 系统设置风格配置编辑器**：采用原生分组表单，兼容 GMCM / Modern Config Menu 元数据，支持实时搜索、单项重置及菜单栏切换原始 JSON 编辑。
*   **存档管理**：查看存档信息、创建与恢复备份、分支复制存档及清理失效模组残留数据。

| 模组设置 | 游戏存档 |
| :---: | :---: |
| <img src="screenshots/mod-config.jpg" width="420" alt="模组设置"> | <img src="screenshots/saves.jpg" width="420" alt="游戏存档"> |

### 🩺 SMAPI 诊断、提醒、性能与隔离区
*   **可读化 SMAPI 日志诊断**：自动汇总缺失依赖、重复安装、版本不兼容、快捷键冲突与资源覆盖冲突，并提供直达修复入口。
*   **性能分析与二分法排错**：测量加载耗时与帧率稳定性，遇到崩溃模组时通过二分法快速定位并一键恢复原状。
*   **隔离区**：自动清理 `.DS_Store`、`._*`、空文件夹等系统垃圾文件，展示精简中文原因并支持一键在访达中显示或移至废纸篓。

| 提醒 | 快捷键冲突 |
| :---: | :---: |
| <img src="screenshots/alerts.jpg" width="420" alt="提醒"> | <img src="screenshots/alerts-keybinds.jpg" width="420" alt="快捷键冲突"> |

| 诊断 — 运行状况 | 诊断 — 日志 |
| :---: | :---: |
| <img src="screenshots/diagnostics-health.jpg" width="420" alt="诊断 运行状况"> | <img src="screenshots/diagnostics-logs.jpg" width="420" alt="诊断 日志"> |

<p align="center">
  <img src="screenshots/diagnostics-performance.jpg" width="560" alt="诊断 — 性能">
</p>

## 安装方式

### 环境要求
*   macOS 14（Sonoma）或更高版本。
*   已安装 macOS 版《星露谷物语》（Steam 或 GOG）。
*   [SMAPI](https://smapi.io/)（可直接在 StarHub 设置内一键安装）。

### 下载与安装
1. 前往 [Releases](https://github.com/JordanQD/StarHub/releases/latest) 下载最新版本压缩包或镜像。
2. 解压后将 `StarHub.app` 拖入 `/Applications`（应用程序）文件夹。
3. 由于应用未经过付费 Apple Developer ID 公证，首次打开时 macOS Gatekeeper 可能会拦截。可通过以下任一方式放行：
   * 前往 **系统设置 → 隐私与安全性** 点击 **仍要打开**；或
   * 在终端执行 `xattr -cr /Applications/StarHub.app`；或使用 [Sentinel](https://github.com/alienator88/Sentinel)。
4. 启动 StarHub，若未自动识别游戏目录，手动选择 `Stardew Valley.app` 即可。

## 开发者指南

项目基于 **Swift** 与 **SwiftUI** 构建，最低支持 **macOS 14**，采用苹果官方 **String Catalog**（`assets/Localizable.xcstrings`）管理三语资源，Bundle ID 为 `com.jordanqd.StarHub`。

```bash
xcodebuild -project StarHub.xcodeproj -scheme StarHub build
swift scripts/check-localizations.swift
./run_tests.sh
```

*   在 Xcode 中打开 `StarHub.xcodeproj`，选择 `StarHub` Scheme 运行（`⌘R`）。
*   贡献代码请参阅 [CONTRIBUTING.md](CONTRIBUTING.md)，安全漏洞请按 [SECURITY.md](SECURITY.md) 私密上报。

## 致谢与协议

本项目基于 [MIT 协议](LICENSE) 开源。

*   由 **JordanQD** 维护（[JordanQD/StarHub](https://github.com/JordanQD/StarHub)）。
*   基于 **mrbabilo** 的 [StarHubFR](https://github.com/mrbabilo/StarHubFR) 与 **AppleBoiy** 的原版 [StarHubTH](https://github.com/AppleBoiy/StarHubTH)。
*   感谢 **ConcernedApe** 创作的 [**Stardew Valley**](https://www.stardewvalley.net)，以及 [**SMAPI**](https://smapi.io/) 与 [**Nexus Mods**](https://www.nexusmods.com/stardewvalley) 社区。完整参考与致谢名单见 [`docs/SOURCES.md`](docs/SOURCES.md)。
