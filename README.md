<p align="center">
  <img src="assets/starhub_banner.jpg" alt="StarHub Banner">
</p>

<p align="center">
  <strong>English</strong> · <a href="README_ZH.md">简体中文</a> · <a href="README_FR.md">Français</a>
</p>

<p align="center">
  <a href="https://swift.org"><img src="https://img.shields.io/badge/Swift-F05138?logo=swift&logoColor=white" alt="Swift"></a>
  <a href="https://developer.apple.com/xcode/swiftui/"><img src="https://img.shields.io/badge/SwiftUI-0288D1?logo=swift&logoColor=white" alt="SwiftUI"></a>
  <a href="#"><img src="https://img.shields.io/badge/Platform-macOS%2014%2B-000000?logo=apple&logoColor=white" alt="macOS 14+"></a>
  <a href="https://github.com/JordanQD/StarHub/releases/latest"><img src="https://img.shields.io/github/v/release/JordanQD/StarHub?label=Release&color=2ea44f" alt="Release"></a>
  <a href="https://www.stardewvalley.net"><img src="https://img.shields.io/badge/Stardew%20Valley-1.6-5BA04E" alt="Stardew Valley 1.6"></a>
  <a href="https://smapi.io"><img src="https://img.shields.io/badge/SMAPI-4.x-6A5ACD" alt="SMAPI 4.x"></a>
  <a href="#"><img src="https://img.shields.io/badge/Languages-EN%20%7C%20ZH--Hans%20%7C%20FR-0055A4" alt="English, Simplified Chinese, and French"></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/License-MIT-yellow" alt="MIT License"></a>
</p>

> [!IMPORTANT]
> **Ongoing macOS HIG Redesign:** Many screens in StarHub are still being migrated to strictly follow Apple's Human Interface Guidelines (HIG). If you spot unpolished layouts, non-native controls, or UX inconsistencies, please [open an issue](https://github.com/JordanQD/StarHub/issues) or submit a PR — feedback and contributions are very welcome!

> [!NOTE]
> **StarHub** is a native macOS Stardew Valley mod manager redesigned following Apple Human Interface Guidelines (HIG) with configurable multi-language mod translation support.
>
> Based on [StarHubFR](https://github.com/mrbabilo/StarHubFR) by **mrbabilo** and originally [StarHubTH](https://github.com/AppleBoiy/StarHubTH) by **AppleBoiy**.

**StarHub is a native SwiftUI mod manager for Stardew Valley on macOS (macOS 14+), available in English, Simplified Chinese, and French.**
Install, organize, configure, translate, and troubleshoot your mods without touching Finder or Terminal — built to stay fast even with hundreds of mods.

User guides: [English Guide](assets/en.lproj/Guide.md) · [简体中文指南](assets/zh-Hans.lproj/Guide.md) · [Guide français](assets/fr.lproj/Guide.md)

## Key Features

> *(Screenshots below are captured in Simplified Chinese; the app supports English, Simplified Chinese, and French natively.)*

### 🏠 Apple-Native Home & Achievement Wall
*   **Instant launch** straight into the main window (no blocking splash screen).
*   **Game overview & quick launch** — launch via SMAPI or Vanilla (`⌘R`), monitor installed mods, updates, and alerts at a glance.
*   **Stardew Valley 1.6 achievement wall** — reads your local save XML directly to display unlocked and locked achievements natively.

| Home & Achievement Wall | Apple Games Integration |
| :---: | :---: |
| <img src="screenshots/home.jpg" width="420" alt="Home"> | <img src="screenshots/app-detail.png" width="420" alt="Apple Games"> |

### 🧭 Discover & Unified Mod Detail
*   **Unified App Store–style Mod Detail page** — seamless experience across both online Nexus Mods and locally installed mods, featuring hero banner, metric strip, version history, screenshot gallery with lightbox, expandable compatibility & language info, and related recommendations.
*   **Language-aware Discover shelves** — Trending, Recently Updated, and a curated language selection shelf that dynamically follows your configured target language in Settings.
*   **Smart update checks** via [smapi.io](https://smapi.io/) without requiring an API key, with optional Nexus API direct downloads and `nxm://` deep-link support.

| Discover | Mod Detail — Overview |
| :---: | :---: |
| <img src="screenshots/discover.jpg" width="420" alt="Discover"> | <img src="screenshots/mod-detail-overview.jpg" width="420" alt="Mod Detail Overview"> |

| Mod Detail — Health | Mod Detail — Manage |
| :---: | :---: |
| <img src="screenshots/mod-detail-health.jpg" width="420" alt="Mod Detail Health"> | <img src="screenshots/mod-detail-manage.jpg" width="420" alt="Mod Detail Manage"> |

### 📦 Mod Library, Profiles, Updates & Backups
*   **Finder-style native tables** for Mods, Mod Profiles, Mod Backups, and Quarantine with instant toolbar search (`⌘F`), sorting, and context menus.
*   **Drag-and-drop installation** (`.zip`, `.7z`, `.rar`) with automatic pack detection, dependency checks, conflict warnings, and preservation of existing `config.json` and i18n translation files.
*   **Atomic enable/disable** — toggles mods via SMAPI's `.FolderName` convention without moving files across folders.
*   **Mod Profiles & Activation History** — switch between mod sets in one click, preview folder changes and diagnostics before activating, and roll back to previous snapshots.
*   **Backups & Maintenance** — automatic install/config backups before overwrites, config diff comparison before restore, and one-click disk cleanup.

| Mod Profiles | Mod Updates |
| :---: | :---: |
| <img src="screenshots/profiles.jpg" width="420" alt="Mod Profiles"> | <img src="screenshots/updates.jpg" width="420" alt="Mod Updates"> |

| Mod Backups — Installs | Mod Backups — Configs |
| :---: | :---: |
| <img src="screenshots/backups-installs.jpg" width="420" alt="Mod Backups Installs"> | <img src="screenshots/backups-configs.jpg" width="420" alt="Mod Backups Configs"> |

| Mod Backups — Restorable Files | Maintenance |
| :---: | :---: |
| <img src="screenshots/backups-files.jpg" width="420" alt="Mod Backups Restorable Files"> | <img src="screenshots/maintenance.jpg" width="420" alt="Maintenance"> |

### 🌐 Multi-Language Mod Translation
*   **Configurable target language** in Settings (Auto, Simplified Chinese, French, Japanese, Korean, German, Spanish, Portuguese, Russian, Italian, Turkish, Hungarian).
*   **Built-in side-by-side i18n editor** — edit key by key with token/placeholder protection so game variables are never broken.
*   **Local AI & optional DeepL assistance** — auto-detects Ollama / LM Studio on your Mac using the game's own glossary, keeping your data local unless you opt in to DeepL.

| Mod Translations | Mod Detail — Translation |
| :---: | :---: |
| <img src="screenshots/translations.jpg" width="420" alt="Mod Translations"> | <img src="screenshots/mod-detail-translation.jpg" width="420" alt="Mod Detail Translation"> |

<p align="center">
  <img src="screenshots/settings-translation.jpg" width="560" alt="Settings — Translation & AI">
</p>

### ⚙️ Native Mod Config Editor & Save Tools
*   **macOS System Settings–style Config Editor** — native grouped `Form` supporting GMCM / Modern Config Menu metadata, live search, per-key reset, and raw JSON mode (accessible from the macOS View menu).
*   **Save Manager** — inspect save metadata, create/restore backups, branch saves, and detect leftover mod data.

| Mod Config Editor | Game Saves |
| :---: | :---: |
| <img src="screenshots/mod-config.jpg" width="420" alt="Mod Config Editor"> | <img src="screenshots/saves.jpg" width="420" alt="Game Saves"> |

### 🩺 SMAPI Diagnostics, Alerts, Performance & Quarantine
*   **Plain-language SMAPI log diagnostics** — highlights missing dependencies, duplicates, version incompatibilities, keybind conflicts, and exclusive asset overlaps.
*   **Performance & binary-search culprit finder** — measure load times & frame stability, isolate crashing mods in minutes, and restore your original setup in one click.
*   **Localized Quarantine table** — automatically sets aside OS junk (`.DS_Store`, `._*`, empty folders) with concise localized reasons and one-click Reveal in Finder / Move to Trash.

| Alerts | Keybind Conflicts |
| :---: | :---: |
| <img src="screenshots/alerts.jpg" width="420" alt="Alerts"> | <img src="screenshots/alerts-keybinds.jpg" width="420" alt="Keybind Conflicts"> |

| SMAPI Diagnostics — Health | SMAPI Diagnostics — Logs |
| :---: | :---: |
| <img src="screenshots/diagnostics-health.jpg" width="420" alt="SMAPI Diagnostics Health"> | <img src="screenshots/diagnostics-logs.jpg" width="420" alt="SMAPI Diagnostics Logs"> |

<p align="center">
  <img src="screenshots/diagnostics-performance.jpg" width="560" alt="SMAPI Diagnostics — Performance">
</p>

## Installation

### Requirements
*   macOS 14 (Sonoma) or later.
*   Stardew Valley installed on macOS (Steam or GOG).
*   [SMAPI](https://smapi.io/) (can be installed directly from StarHub Settings).

### Download & Install
1. Download the latest release from [Releases](https://github.com/JordanQD/StarHub/releases/latest).
2. Extract and drag `StarHub.app` into `/Applications`.
3. Because the app is not notarized with a paid Apple Developer ID, macOS Gatekeeper may block the first launch. Either:
   * Open **System Settings → Privacy & Security** and click **Open Anyway**, or
   * Run `xattr -cr /Applications/StarHub.app` in Terminal, or use [Sentinel](https://github.com/alienator88/Sentinel).
4. Launch StarHub and confirm your Stardew Valley game folder if it isn't detected automatically.

## For Developers

Built with **Swift** and **SwiftUI**, targeting **macOS 14+**, using Apple's **String Catalog** (`assets/Localizable.xcstrings`) and Bundle ID `com.jordanqd.StarHub`.

```bash
xcodebuild -project StarHub.xcodeproj -scheme StarHub build
swift scripts/check-localizations.swift
./run_tests.sh
```

*   Open `StarHub.xcodeproj` in Xcode and run the `StarHub` scheme (`⌘R`).
*   See [CONTRIBUTING.md](CONTRIBUTING.md) for guidelines and [SECURITY.md](SECURITY.md) for reporting security issues.

## Credits & License

Released under the [MIT License](LICENSE).

*   Maintained by **JordanQD** ([JordanQD/StarHub](https://github.com/JordanQD/StarHub)).
*   Forked from [StarHubFR](https://github.com/mrbabilo/StarHubFR) by **mrbabilo** and originally [StarHubTH](https://github.com/AppleBoiy/StarHubTH) by **AppleBoiy**.
*   Built for [**Stardew Valley**](https://www.stardewvalley.net) by **ConcernedApe**, powered by [**SMAPI**](https://smapi.io/) and [**Nexus Mods**](https://www.nexusmods.com/stardewvalley). See [`docs/SOURCES.md`](docs/SOURCES.md) for the full list of upstream references and inspirations.
