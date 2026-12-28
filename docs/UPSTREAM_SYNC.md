# Upstream Sync Baseline

This document tracks the selective upstream sync status from [`mrbabilo/StarHubFR`](https://github.com/mrbabilo/StarHubFR) (local clone: `/Users/jordan_qd/Developer/StarHubFR`) into `JordanQD/StarHub`.

> Because `JordanQD/StarHub` uses `StarHub/` paths, `com.jordanqd.StarHub` Bundle ID, Apple String Catalog (`assets/Localizable.xcstrings` with `en` / `fr` / `zh-Hans`), and a native macOS HIG UI, upstream changes are **selectively ported** rather than merged via `git merge upstream/main`.

## Current Baseline

- **Upstream Repository**: `https://github.com/mrbabilo/StarHubFR.git` (`upstream/main`)
- **Synced Up To Commit**: `9f5505e4` (`feat(sources): catalogue des recouvrements remesuré (Stardropium 0.4.0, UltraSmooth 2.9.23)`)
- **Last Synced**: 2026-12-28

## Synced Scope (`d0806d35..27bebc50`)

### Step 1 — Core Fixes & Mod Compatibility (`12f9ee51`)
- `27bebc50`: `ManifestVersionPatcher` switched to `ManifestJSON.decode` (fixes `//****` line comments).
- `c0ff1704` (X157): `SaveManager` XML serialization switched to `.nodePreserveAll`.
- `280eac5e` (X158): `SaveGameInfo` synchronization via `SavePlayerFields.replacingRootChild` / `rootBlock`.
- `b67051f0`: `PerformanceOverlap` bumped to UltraSmooth 2.9.6 / SDV-Radiance 2.5.1.

### Step 2 — B6 Full Save Editor (`280eac5e..27bebc50`)
- **Save Document & Editing Core**: `SaveDocument*`, `SaveFarmerSheet`, `SaveSkills`, `SaveChest*`, `SaveContents`, `PureBinarySave+Editing`, `SaveGameInfo`, `SaveManager` (`fetchContents` / `writeEdits`), `SaveEditSession`.
- **XNB & Item Catalog Engine**: `XnbContainer`, `XnbSchema`, `XnbSchemas+Objects`, `XnbTypedReader`, `XnbTexture`, `PngTexture`, `ItemIconSheets`, `GameCatalog`, `ContentPatcherObjects`, `ModObjectsMemory`.
- **UI (macOS HIG Redesign)**: `SaveDetailView` (Chests segment + unified save bar & discard/stale alerts), `SaveEditorView`, `SaveEditorStatsSections`, `SaveEditorInventorySection`, `SaveChestsView`, `ItemIconView`, `SaveActionsMenu`.
- **Localization**: All 35 new B6 keys added across `en`, `fr`, and `zh-Hans` in `assets/Localizable.xcstrings` (and 3 deprecated keys removed).
- **Tests**: Ported all 20 upstream test files (`SaveManagerTests`, `XnbStringDictionaryReaderTests`, `NavigationStoreTests`, `FolderArchiveTests` flake fix `4ff2414b`).

### Step 3 — Upstream `v1.75.0` & Performance Overlap Re-measurement (`27bebc50..9f5505e4`)
- `9f5505e4`: Updated `PerformanceOverlap.swift` and `PerformanceOverlapTests.swift` to UltraSmooth 2.9.23, SDV-Radiance 2.5.2, and Stardropium 0.4.0 (23 shared patched methods between UltraSmooth and Stardropium).
- Upstream `ModContinuousList` (`14ce324d` / `1040a8df`) intentionally skipped as `JordanQD/StarHub` already uses a continuous native macOS `Table` / list layout without 12-item pagination.

## Intentionally Skipped
- Upstream agent/workflow/documentation housekeeping commits (`AGENTS.md`, `docs/agents/`, `docs/ROADMAP.md`, `.claude/`).
- Upstream `.lproj/Localizable.strings` files (replaced by `assets/Localizable.xcstrings` in this fork).
