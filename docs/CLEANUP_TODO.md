# Deferred Cleanup Checklist — Lightweight Native Slim-Down

Created on branch `refactor/lightweight-hig-slimdown`.

The UI layer, navigation entry points, and app startup hooks for **Performance Probe / Benchmark Lab** and **Save Editor / Chests Editor** have been removed. The following underlying `StarHubTHCore` models, stores, ViewModel bridges, localization keys, and SPM tests are intentionally retained for a dedicated follow-up Core cleanup pass:

## 1. Performance Probe, Benchmark, Guided Pilot, SLO & Stardropium

- **Models (`StarHub/Models/`)**:
  - `BenchmarkPlan.swift`, `BenchmarkSides.swift`, `BenchmarkSnapshot.swift`, `BenchmarkVerdict.swift`
  - `GuidedPlan.swift`, `GuidedPilotPlan.swift`, `GuidedPilotVerdict.swift`, `GuidedPilotStateStore.swift`, `GuidedPilotProbeReads.swift`, `GuidedPilotSaveChoice.swift`, `GuidedPilotProgress.swift`
  - `ModImpact.swift`, `ModImpactFormat.swift`, `ModImpactHistory.swift`, `ModImpactSample.swift`
  - `PerformanceDiagnosticKind.swift`
  - `ProbeAnalysis.swift`, `ProbeBundle.swift`, `ProbeComparableMinutes.swift`, `ProbeComparison.swift`, `ProbeComparisonChart.swift`, `ProbeComparisonQuality.swift`, `ProbeComparisonScope.swift`, `ProbeCosts.swift`, `ProbeFiles.swift`, `ProbeHarmonyMap.swift`, `ProbeImpactPresentation.swift`, `ProbeInventory.swift`, `ProbeInventoryDiff.swift`, `ProbeJSON.swift`, `ProbeLoadBreakdown.swift`, `ProbeLoadComparison.swift`, `ProbeLoadOrder.swift`, `ProbeLoadRecord.swift`, `ProbeMeasurements.swift`, `ProbeMemoryTrend.swift`, `ProbeMetricComparison.swift`, `ProbeMetricResult.swift`, `ProbeOptions.swift`, `ProbeOverlaps.swift`, `ProbePerformance.swift`, `ProbePerformanceActions.swift`, `ProbePerformanceActions+Undo.swift`, `ProbePerformanceSnapshot.swift`, `ProbePerformanceSummary.swift`, `ProbeScene.swift`, `ProbeSegments.swift`, `ProbeSessions.swift`, `ProbeSessionsIndex.swift`
  - `SloDiagnosticContract.swift`, `SloDiagnosticExclusion.swift`, `SloDiagnosticLog.swift`, `SloDiagnosticPresentation.swift`, `SloDiagnosticReport.swift`, `SloDiagnosticSources.swift`, `SloDiagnosticTransaction.swift`, `SloOptimizerConfig.swift`
  - `StardropiumMemoryReport.swift`, `UltraSmoothMeasureSetting.swift`
- **Stores (`StarHub/Stores/`)**:
  - `BenchmarkRunner.swift`, `GuidedPilotRunner.swift`, `GuidedPilotRuntime.swift`
  - `ModImpactStore.swift`, `ProbeOptionsFile.swift`, `ProbePerformanceStore.swift`
  - `SloDiagnosticSessionStore.swift`, `SloDiagnosticSessionStore+Completion.swift`, `SessionEnvironmentStore.swift`, `UltraSmoothMeasure+Live.swift`
- **ViewModel / App / Build Phase**:
  - `StarHubViewModel.swift`: `modImpactStore`, `benchmark`, `pilot`, `probe` helpers
  - `StarHub.xcodeproj`: `Embed Release Probe` Run Script phase (if Probe mod bundling is no longer needed)
  - `StarHub/Views/ModDetailSections.swift`: `ProbeManualSection` (unused)
  - `StarHub/Views/InterruptedOperationsNotice.swift`: `.benchmark` / `.pilot` restore branches
- **Localization**:
  - `L10n+HomeProbeUpdate.swift`, `L10n+PerformanceEvidence.swift`, `L10n+PerformancePilot.swift`, `L10n+PerformanceSloDiagnostic.swift`, `L10n+PerformanceTextures.swift`, `L10n+StardropiumDiagnostic.swift`, `L10n+StardropiumMemory.swift`, `L10n+UltraSmoothMeasure.swift` (and corresponding keys in `assets/*.lproj/Localizable.strings`)
- **Tests (`Tests/` + `Package.swift`)**:
  - `BenchmarkTests`, `Probe*Tests`, `SloDiagnosticTests`, `GuidedPilotTests`, `ModImpactTests`

> Note: Keep `PerformanceOverlap.swift` and `PerformanceOverlapSection.swift` — they are static known-conflict checks for competing optimizer mods, not part of the Probe/Benchmark lab.

## 2. Save Editor & Chests Editor

- **Models & Stores**:
  - `StarHub/Models/SaveChest.swift`, `StarHub/Models/SaveChestListing.swift`, `StarHub/Models/InventoryItem.swift`
  - `StarHub/Stores/SaveEditSession.swift`
  - `StarHub/Stores/NavigationStore.swift`: `editSession` (can simplify back to `editingSave: SaveGameInfo?` without loading XML inventory/chests)
- **ViewModel / Services**:
  - `StarHubViewModel.swift`: `saveEdits(...)`, `isSaveStale(...)`
- **Tests**:
  - `Tests/SaveManagerTests/SaveEditSessionTests.swift` (save editing/chests cases)

## 3. Legacy / Unused Helpers

- `StarHub/Views/Components/DataActions.swift`: `MaintenanceModActions` (actions moved into `ModBulkToggleMenu`)
- `StarHub/Views/Components/PageChrome.swift`: `PageHeader` (no longer used by any view; can be removed once confirmed)
- Remaining `.foregroundColor(` calls across untouched Views (~430 occurrences) — gradually migrate to `.foregroundStyle(`.

## 4. In-App Log Viewer (Replaced by macOS Console.app)

- Removed UI: `LogsView.swift`, `LogEntryRow.swift`, `SystemAlertsView.swift`, `SystemAlertsView+EmptyState.swift`, `SystemAlertsComponents.swift`.
- Retained Core/Store helpers for future cleanup if no longer needed:
  - `StarHub/Models/LogNoise.swift` (consecutive log folding helpers)
  - `StarHub/Stores/NavigationStore.swift`: `pendingLogFocus`, `pendingLogSection`, `pendingLogSearchFocus`, `alertsSegment`
