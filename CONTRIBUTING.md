# Contributing to StarHub

**English** · [简体中文](#参与贡献-starhub) · [Français](#contribuer-à-starhub)

Thank you for your interest in **StarHub**, a native macOS mod manager for Stardew Valley.

## Reporting Issues & Suggestions
- Open an [issue](https://github.com/JordanQD/StarHub/issues) after searching existing ones to avoid duplicates.
- **Never report security vulnerabilities in a public issue**: see [SECURITY.md](SECURITY.md).

## Localization
- App UI strings live in Apple's String Catalog: `assets/Localizable.xcstrings` (`en`, `zh-Hans`, `fr`).
- Keys are referenced through `StarHub/Localization/L10n.swift` (and its extensions). Keep all three languages in sync and preserve format specifiers.
- User guides live in `assets/{en,fr,zh-Hans}.lproj/Guide.md`.

## Building & Testing
- Requires macOS 14+ and Xcode (Command Line Tools alone are not sufficient).

```bash
xcodebuild -project StarHub.xcodeproj -scheme StarHub build
swift scripts/check-localizations.swift
./run_tests.sh
```

## Pull Requests
1. Fork the repository and create a branch from `main`.
2. Keep commits focused using conventional prefixes (`feat:`, `fix:`, `chore:`, `docs:`).
3. Ensure `xcodebuild`, `swift scripts/check-localizations.swift`, and `./run_tests.sh` pass with zero errors.

---

# 参与贡献 StarHub

感谢你对 **StarHub**（macOS 原生星露谷物语模组管理器）的关注！

## 反馈问题与建议
- 提交前请先检索已有 [Issues](https://github.com/JordanQD/StarHub/issues)，避免重复提交。
- **切勿在公开 Issue 中披露安全漏洞**，请参阅 [SECURITY.md](SECURITY.md)。

## 本地化
- 应用界面文案统一维护在苹果官方 String Catalog：`assets/Localizable.xcstrings`（包含 `en`、`zh-Hans`、`fr`）。
- 代码通过 `StarHub/Localization/L10n.swift` 引用键值；新增或修改文案时请保持三语同步及格式化占位符一致。
- 用户指南位于 `assets/{en,fr,zh-Hans}.lproj/Guide.md`。

## 编译与测试
- 需要 macOS 14+ 与完整版 Xcode（仅安装 Command Line Tools 无法编译 SwiftUI 宏）。

```bash
xcodebuild -project StarHub.xcodeproj -scheme StarHub build
swift scripts/check-localizations.swift
./run_tests.sh
```

## 提交 Pull Request
1. Fork 仓库并从 `main` 创建功能分支。
2. 保持提交记录清晰，推荐使用 Conventional Commits 前缀（`feat:`、`fix:`、`chore:`、`docs:`）。
3. 提交前确保 `xcodebuild`、`swift scripts/check-localizations.swift` 与 `./run_tests.sh` 全部通过。

---

# Contribuer à StarHub

Merci de votre intérêt pour **StarHub**, gestionnaire de mods Stardew Valley natif pour macOS.

## Signaler un problème ou proposer une idée
- Ouvrez une [issue](https://github.com/JordanQD/StarHub/issues) après avoir vérifié qu'elle n'existe pas déjà.
- **N'ouvrez jamais d'issue publique pour une faille de sécurité** : consultez [SECURITY.md](SECURITY.md).

## Localisation
- Les chaînes de l'interface vivent dans le String Catalog Apple `assets/Localizable.xcstrings` (`en`, `zh-Hans`, `fr`).
- Les clés passent par `StarHub/Localization/L10n.swift` ; gardez les trois langues et les arguments de format synchronisés.
- Les guides utilisateur se trouvent dans `assets/{en,fr,zh-Hans}.lproj/Guide.md`.

## Compiler et tester
- Nécessite macOS 14+ et Xcode complet (les seuls Command Line Tools ne suffisent pas).

```bash
xcodebuild -project StarHub.xcodeproj -scheme StarHub build
swift scripts/check-localizations.swift
./run_tests.sh
```

## Proposer une pull request
1. Forkez le dépôt et créez une branche depuis `main`.
2. Utilisez des commits clairs (`feat:`, `fix:`, `chore:`, `docs:`).
3. Vérifiez que `xcodebuild`, `swift scripts/check-localizations.swift` et `./run_tests.sh` passent sans erreur.
