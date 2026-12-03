# Security Policy

**English** · [简体中文](#安全策略) · [Français](#politique-de-sécurité)

## Supported Versions
Only the [latest release](https://github.com/JordanQD/StarHub/releases/latest) receives security fixes.

## Scope
StarHub downloads, extracts, and installs mod archives (`.zip`, `.7z`, `.rar`), writes into the Stardew Valley game folder, stores Nexus / DeepL API keys in the macOS Keychain, and handles `nxm://` deep links. Examples of valid vulnerabilities include:
- Path traversal (`../` or symlinks) writing outside `Mods/` or bypassing archive size limits.
- Leaking API keys (in logs, plaintext files, or unintended network requests).
- Arbitrary code execution triggered by a mod manifest or config file.
- Crafted `nxm://` links triggering unintended actions.

Malicious mods themselves should be reported directly to Nexus Mods.

## Reporting a Vulnerability
**Do not open a public issue.** Use GitHub's private reporting on the repository's **Security** tab: [Report a vulnerability](https://github.com/JordanQD/StarHub/security/advisories/new). Include your StarHub version, macOS version, reproduction steps, and observed impact.

---

# 安全策略

## 支持的版本
仅[最新发布版本](https://github.com/JordanQD/StarHub/releases/latest)会获得安全修复。

## 安全漏洞范围
StarHub 会下载、解压并安装模组压缩包（`.zip`、`.7z`、`.rar`），写入星露谷游戏目录，在 macOS 钥匙串中保存 Nexus / DeepL API 密钥，并处理 `nxm://` 链接。以下情况属于安全漏洞：
- 压缩包路径穿越（`../` 或符号链接）导致向 `Mods/` 目录外写入文件，或绕过体积限制；
- API 密钥泄露（写入日志、明文文件或发送到非预期域名）；
- 模组清单或配置文件触发应用执行任意代码；
- 构造恶意 `nxm://` 链接触发非预期操作。

恶意模组本身不属于 StarHub 漏洞，请直接向 Nexus Mods 举报。

## 报告方式
**请勿提交公开 Issue。** 请使用仓库 **Security** 标签页的私密通道：[报告漏洞](https://github.com/JordanQD/StarHub/security/advisories/new)，并附上 StarHub 版本、macOS 版本、复现步骤与影响说明。

---

# Politique de sécurité

## Versions suivies
Seule la [dernière version publiée](https://github.com/JordanQD/StarHub/releases/latest) reçoit des correctifs.

## Ce qui compte comme une faille
StarHub télécharge, décompresse et installe des archives de mods (`.zip`, `.7z`, `.rar`), écrit dans le dossier du jeu, conserve les clés API Nexus / DeepL dans le trousseau macOS et traite les liens `nxm://`. Exemples :
- une archive écrivant hors de `Mods/` (chemin `../`, lien symbolique) ou contournant les limites de taille ;
- une fuite de clé API (journal, fichier en clair, requête vers un domaine tiers) ;
- un manifeste ou fichier de configuration faisant exécuter du code par l'app ;
- un lien `nxm://` forgé déclenchant une action non voulue.

Un mod malveillant en lui-même doit être signalé directement sur Nexus Mods.

## Signaler une faille
**N'ouvrez pas d'issue publique.** Utilisez le signalement privé GitHub dans l'onglet **Security** : [Report a vulnerability](https://github.com/JordanQD/StarHub/security/advisories/new), en indiquant la version de StarHub, celle de macOS, les étapes de reproduction et l'impact.
