<p align="center">
  <img src="assets/starhub_banner.jpg" alt="StarHub Banner">
</p>

<p align="center">
  <a href="README.md">English</a> · <a href="README_ZH.md">简体中文</a> · <strong>Français</strong>
</p>

<p align="center">
  <a href="https://swift.org"><img src="https://img.shields.io/badge/Swift-F05138?logo=swift&logoColor=white" alt="Swift"></a>
  <a href="https://developer.apple.com/xcode/swiftui/"><img src="https://img.shields.io/badge/SwiftUI-0288D1?logo=swift&logoColor=white" alt="SwiftUI"></a>
  <a href="#"><img src="https://img.shields.io/badge/Plateforme-macOS%2014%2B-000000?logo=apple&logoColor=white" alt="macOS 14+"></a>
  <a href="https://github.com/JordanQD/StarHub/releases/latest"><img src="https://img.shields.io/github/v/release/JordanQD/StarHub?label=Version&color=2ea44f" alt="Version"></a>
  <a href="https://www.stardewvalley.net"><img src="https://img.shields.io/badge/Stardew%20Valley-1.6-5BA04E" alt="Stardew Valley 1.6"></a>
  <a href="https://smapi.io"><img src="https://img.shields.io/badge/SMAPI-4.x-6A5ACD" alt="SMAPI 4.x"></a>
  <a href="#"><img src="https://img.shields.io/badge/Langues-EN%20%7C%20ZH--Hans%20%7C%20FR-0055A4" alt="Anglais, chinois simplifié et français"></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/Licence-MIT-yellow" alt="Licence MIT"></a>
</p>

> [!IMPORTANT]
> **Refonte macOS HIG en cours :** De nombreux écrans de StarHub ne suivent pas encore entièrement les Human Interface Guidelines (HIG) d'Apple. N'hésitez pas à [ouvrir une issue](https://github.com/JordanQD/StarHub/issues) ou une pull request pour signaler tout défaut d'interface ou aider à les améliorer !

> [!NOTE]
> **StarHub** est un gestionnaire de mods Stardew Valley natif pour macOS, repensé selon les recommandations macOS HIG d'Apple avec une prise en charge multilingue de la traduction de mods.
>
> Dérivé de [StarHubFR](https://github.com/mrbabilo/StarHubFR) par **mrbabilo** et du projet original [StarHubTH](https://github.com/AppleBoiy/StarHubTH) par **AppleBoiy**.

**StarHub est un gestionnaire de mods Stardew Valley natif SwiftUI pour macOS (macOS 14+), disponible en anglais, en chinois simplifié et en français.**
Installez, organisez, configurez, traduisez et dépannez vos mods sans passer par le Finder ni le terminal — même avec plusieurs centaines de mods.

Guides utilisateur : [Guide français](assets/fr.lproj/Guide.md) · [English Guide](assets/en.lproj/Guide.md) · [简体中文指南](assets/zh-Hans.lproj/Guide.md)

## Fonctionnalités principales

> *(Les captures ci-dessous sont en chinois simplifié ; l'application prend en charge nativement l'anglais, le chinois simplifié et le français.)*

### 🏠 Accueil natif & Mur des succès
*   **Ouverture instantanée** directement sur la fenêtre principale (sans écran de chargement bloquant).
*   **Vue d'ensemble et lancement rapide** — lancez le jeu via SMAPI ou en Vanilla (`⌘R`), consultez d'un coup d'œil vos mods, mises à jour et alertes.
*   **Mur des succès Stardew Valley 1.6** — lit directement le XML de vos sauvegardes locales pour afficher vos succès débloqués et restants.

| Accueil & Succès | Intégration Apple Jeux |
| :---: | :---: |
| <img src="screenshots/home.jpg" width="420" alt="Accueil"> | <img src="screenshots/app-detail.png" width="420" alt="Apple Jeux"> |

### 🧭 Découvrir & Fiche de mod unifiée
*   **Fiche unifiée style macOS App Store** — expérience homogène entre les mods Nexus en ligne et vos mods installés : bannière, barre d'indicateurs, historique des versions, galerie de captures avec aperçu plein écran, compatibilité et langues, et recommandations associées.
*   **Vitrine adaptée à votre langue** — Tendances, Récents et une sélection linguistique qui suit automatiquement la langue cible choisie dans les Réglages.
*   **Mises à jour sans compte** via [smapi.io](https://smapi.io/), avec téléchargement direct Nexus (API) et prise en charge des liens `nxm://` en option.

| Découvrir | Fiche de mod — Aperçu |
| :---: | :---: |
| <img src="screenshots/discover.jpg" width="420" alt="Découvrir"> | <img src="screenshots/mod-detail-overview.jpg" width="420" alt="Fiche Aperçu"> |

| Fiche de mod — Santé | Fiche de mod — Gestion |
| :---: | :---: |
| <img src="screenshots/mod-detail-health.jpg" width="420" alt="Fiche Santé"> | <img src="screenshots/mod-detail-manage.jpg" width="420" alt="Fiche Gestion"> |

### 📦 Bibliothèque, Profils, Mises à jour & Sauvegardes
*   **Tableaux natifs style Finder** pour les mods, profils, sauvegardes et quarantaine avec recherche en barre d'outils (`⌘F`), tri et menus contextuels.
*   **Glisser-déposer d'archives** (`.zip`, `.7z`, `.rar`) avec détection automatique (mod seul ou pack), vérification des dépendances et conflits, et conservation des `config.json` et fichiers de traduction existants.
*   **Activation atomique** — active ou met en pause un mod via le préfixe pointé `.NomDuDossier` reconnu par SMAPI, sans déplacer les fichiers entre dossiers.
*   **Profils et historique d'activation** — changez d'ensemble de mods en un clic, prévisualisez les changements et diagnostics avant activation, et revenez à un instantané antérieur.
*   **Sauvegardes et entretien** — sauvegardes automatiques avant écrasement, comparaison de configuration avant restauration, et nettoyage disque en un clic.

| Profils de mods | Mises à jour |
| :---: | :---: |
| <img src="screenshots/profiles.jpg" width="420" alt="Profils"> | <img src="screenshots/updates.jpg" width="420" alt="Mises à jour"> |

| Sauvegardes — Installations | Sauvegardes — Configurations |
| :---: | :---: |
| <img src="screenshots/backups-installs.jpg" width="420" alt="Sauvegardes Installations"> | <img src="screenshots/backups-configs.jpg" width="420" alt="Sauvegardes Configurations"> |

| Sauvegardes — Fichiers récupérables | Entretien |
| :---: | :---: |
| <img src="screenshots/backups-files.jpg" width="420" alt="Fichiers récupérables"> | <img src="screenshots/maintenance.jpg" width="420" alt="Entretien"> |

### 🌐 Traduction multilingue des mods
*   **Langue cible configurable** dans les Réglages (Automatique, chinois simplifié, français, japonais, coréen, allemand, espagnol, portugais, russe, italien, turc, hongrois).
*   **Éditeur i18n intégré clé par clé** — côte à côte avec protection des marqueurs et variables du jeu.
*   **IA locale et secours DeepL facultatif** — détecte automatiquement Ollama / LM Studio sur votre Mac avec le glossaire du jeu, sans rien envoyer hors de votre machine sauf si vous activez DeepL.

| Traductions | Fiche de mod — Traduction |
| :---: | :---: |
| <img src="screenshots/translations.jpg" width="420" alt="Traductions"> | <img src="screenshots/mod-detail-translation.jpg" width="420" alt="Fiche Traduction"> |

<p align="center">
  <img src="screenshots/settings-translation.jpg" width="560" alt="Réglages — Traduction & IA">
</p>

### ⚙️ Éditeur de configuration & Sauvegardes de partie
*   **Éditeur de configuration style Réglages Système macOS** — formulaire groupé natif prenant en charge les métadonnées GMCM / Modern Config Menu, recherche en direct, réinitialisation par option et mode JSON brut (via le menu Présentation).
*   **Gestionnaire de parties** — inspection des sauvegardes, création/restauration de copies, duplication et détection des données résiduelles de mods.

| Éditeur de configuration | Parties enregistrées |
| :---: | :---: |
| <img src="screenshots/mod-config.jpg" width="420" alt="Configuration"> | <img src="screenshots/saves.jpg" width="420" alt="Parties"> |

### 🩺 Diagnostic SMAPI, Alertes, Performances & Quarantaine
*   **Diagnostic lisible du journal SMAPI** — met en évidence dépendances manquantes, doublons, incompatibilités, conflits de raccourcis et recouvrements d'assets exclusifs.
*   **Performances et recherche par dichotomie** — mesurez les temps de chargement et la fluidité, isolez rapidement un mod fautif et remettez votre installation en place en un clic.
*   **Quarantaine localisée** — met automatiquement à l'écart les fichiers parasites système (`.DS_Store`, `._*`, dossiers vides) avec motif localisé concis et accès direct dans le Finder ou vers la Corbeille.

| Alertes | Conflits de raccourcis |
| :---: | :---: |
| <img src="screenshots/alerts.jpg" width="420" alt="Alertes"> | <img src="screenshots/alerts-keybinds.jpg" width="420" alt="Raccourcis"> |

| Diagnostic SMAPI — Santé | Diagnostic SMAPI — Journaux |
| :---: | :---: |
| <img src="screenshots/diagnostics-health.jpg" width="420" alt="Diagnostic Santé"> | <img src="screenshots/diagnostics-logs.jpg" width="420" alt="Diagnostic Journaux"> |

<p align="center">
  <img src="screenshots/diagnostics-performance.jpg" width="560" alt="Diagnostic SMAPI — Performances">
</p>

## Installation

### Configuration requise
*   macOS 14 (Sonoma) ou ultérieur.
*   Stardew Valley installé sur macOS (Steam ou GOG).
*   [SMAPI](https://smapi.io/) (installable directement depuis les Réglages de StarHub).

### Télécharger et installer
1. Téléchargez la dernière version depuis la page [Releases](https://github.com/JordanQD/StarHub/releases/latest).
2. Décompressez l'archive et glissez `StarHub.app` dans `/Applications`.
3. L'app n'étant pas notarisée avec un certificat Apple Developer payant, Gatekeeper peut bloquer le premier lancement. Vous pouvez :
   * ouvrir **Réglages Système → Confidentialité et sécurité** puis cliquer sur **Ouvrir quand même**, ou
   * exécuter `xattr -cr /Applications/StarHub.app` dans le Terminal, ou utiliser [Sentinel](https://github.com/alienator88/Sentinel).
4. Lancez StarHub et sélectionnez `Stardew Valley.app` si le dossier du jeu n'est pas détecté automatiquement.

## Pour les développeurs

Développé en **Swift** et **SwiftUI** pour **macOS 14+**, avec **String Catalog** Apple (`assets/Localizable.xcstrings`) et identifiant de bundle `com.jordanqd.StarHub`.

```bash
xcodebuild -project StarHub.xcodeproj -scheme StarHub build
swift scripts/check-localizations.swift
./run_tests.sh
```

*   Ouvrez `StarHub.xcodeproj` dans Xcode et lancez le schéma `StarHub` (`⌘R`).
*   Consultez [CONTRIBUTING.md](CONTRIBUTING.md) pour contribuer et [SECURITY.md](SECURITY.md) pour signaler une vulnérabilité.

## Crédits & Licence

Publié sous [licence MIT](LICENSE).

*   Maintenu par **JordanQD** ([JordanQD/StarHub](https://github.com/JordanQD/StarHub)).
*   Fork de [StarHubFR](https://github.com/mrbabilo/StarHubFR) par **mrbabilo** et du projet original [StarHubTH](https://github.com/AppleBoiy/StarHubTH) par **AppleBoiy**.
*   Conçu pour [**Stardew Valley**](https://www.stardewvalley.net) par **ConcernedApe**, avec [**SMAPI**](https://smapi.io/) et [**Nexus Mods**](https://www.nexusmods.com/stardewvalley). Liste complète des références et inspirations dans [`docs/SOURCES.md`](docs/SOURCES.md).
