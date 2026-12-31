// swift-tools-version:6.0
import PackageDescription

let package = Package(
    name: "StarHubCore",
    platforms: [.macOS(.v14)], // matches Info.plist's LSMinimumSystemVersion
    products: [
        .library(name: "StarHubCore", targets: ["StarHubCore"]),
    ],
    targets: [
        .target(
            name: "StarHubCore",
            path: "StarHub",
            sources: [
                "Models/ModItem.swift",
                "App/UDKey.swift",
                "Models/ModConfigBackup.swift",
                "Services/Backups/ModConfigBackupManager.swift",
                "Extensions/DictionaryExtensions.swift",
                "Models/ZipModInfo.swift",
                "Models/NexusCategory.swift",
                "Models/ModInstallBackup.swift",
                "Services/Backups/ModInstallBackupManager.swift",
                "Services/Mods/ModZipInstaller.swift",
                "Services/Backups/BackupTrash.swift",
                "Services/Mods/ModZipInstaller+FlatRoot.swift",
                "Services/Mods/ModZipStructure.swift",
                "Services/Mods/ModFolderRepairer.swift",
                "Services/Mods/ModFolderRepairer+Report.swift",
                "Services/Saves/SaveManager.swift",
                "Services/Saves/SaveGameInfo.swift",
                "Models/SidebarDestination.swift",
                "Models/ProbeOptions.swift",
                "Models/SidebarOrder.swift",
                "Models/CommandPaletteSearch.swift",
                "Models/FolderRescanPolicy.swift",
                "Models/InventoryItem.swift",
                "Models/NxmLink.swift",
                "Models/NexusDownloadQueue.swift",
                "Models/NexusDownloadAPI.swift",
                "Models/NexusFileDownload.swift",
                "Models/NexusRequestBuilder.swift",
                "Models/NexusModStats.swift",
                "Models/NexusEndorsement.swift",
                "Models/SmapiInstallerLimits.swift",
                "Models/ChildProcessEnvironment.swift",
                "Models/SmapiInstallerInvocation.swift",
                "Models/SmapiInstallMarker.swift",
                "Models/SmapiVersionEvidence.swift",
                "Models/SteamLoginUsers.swift",
                "Models/GameDirLocator.swift",
                "Models/OnboardingStep.swift",
                "Models/RequestEpoch.swift",
                "Models/NexusRateLimitGate.swift",
                "Models/NexusQuota.swift",
                "Models/NexusAccount.swift",
                "Models/NexusModSearch.swift",
                "Models/NexusModDetailV2.swift",
                "Models/NexusTranslationLinks.swift",
                "Models/FrenchTranslationSweep.swift",
                "Models/TranslationHitVerdicts.swift",
                "Models/NexusSearchError.swift",
                "Models/DiscoveryState.swift",
                "Models/ModCatalog.swift",
                "Models/InstalledTranslation.swift",
                "Models/TranslationDuplicateGuard.swift",
                "Models/TranslationDuplicatePrompt.swift",
                "Models/TranslationLinkConfirmation.swift",
                "Models/TranslationLinkManifest.swift",
                "Models/TranslationLinkProposal.swift",
                "Models/TranslationTargetLanguage.swift",
                "Models/InstalledTranslationStore.swift",
                "Models/ManifestlessArchive.swift",
                "Models/ManifestlessArchive+Locale.swift",
                "Models/ArchivePaths.swift",
                "Models/NexusArchiveName.swift",
                "Models/ManifestlessInstaller.swift",
                "Models/ManifestVersionPatcher.swift",
                "Models/DescriptionBlockParser.swift",
                "Models/DescriptionInlineMarkdown.swift",
                "Models/CompatibilityNote.swift",
                "Models/ContentPatcherConflicts.swift",
                "Models/ModConflictVerdicts.swift",
                "Models/KnownIncompatibilities.swift",
                "Models/PureBinarySave.swift",
                "Models/PureBinarySave+File.swift",
                "Models/PerformanceOverlap.swift",
                "Models/ProbeJSON.swift",
                "Models/ProbeSessions.swift",
                "Models/ProbeScene.swift",
                "Models/ProbeHarmonyMap.swift",
                "Models/ProbeFiles.swift",
                "Models/ProbeInventory.swift",
                "Models/ProbeSegments.swift",
                "Models/ProbeComparableMinutes.swift",
                "Models/ProbeComparison.swift",
                "Models/ProbeComparisonScope.swift",
                "Models/ProbeMetricResult.swift",
                "Models/ProbeMetricComparison.swift",
                "Models/ProbeComparisonQuality.swift",
                "Models/ProbeMemoryTrend.swift",
                "Models/ProbePerformanceSummary.swift",
                "Models/ProbePerformanceSnapshot.swift",
                "Models/ProbeImpactPresentation.swift",
                "Models/ProbeSessionsIndex.swift",
                "Models/ProbeInventoryDiff.swift",
                "Models/ProbeCosts.swift",
                "Models/ProbeMeasurements.swift",
                "Models/GuidedPlan.swift",
                "Models/GuidedPilotPlan.swift",
                "Models/GuidedPilotVerdict.swift",
                "Models/GuidedPilotStateStore.swift",
                "Stores/GuidedPilotRunner.swift",
                "Stores/GuidedPilotRuntime.swift",
                "Models/GuidedPilotProbeReads.swift",
                "Models/GuidedPilotSaveChoice.swift",
                "Models/GuidedPilotProgress.swift",
                "Models/BenchmarkPlan.swift",
                "Models/BenchmarkSnapshot.swift",
                "Models/BenchmarkVerdict.swift",
                "Models/BenchmarkSides.swift",
                "Models/GuidedMeasurements.swift",
                "Models/GuidedProtocol.swift",
                "Models/ProbeAnalysis.swift",
                "Models/ProbePerformance.swift",
                "Models/ProbeComparisonChart.swift",
                "Models/ProbePerformanceActions.swift",
                "Models/UltraSmoothMeasureSetting.swift",
                "Models/ProbePerformanceActions+Undo.swift",
                "Models/ProbeOverlaps.swift",
                "Models/ProbeLoadRecord.swift",
                "Models/SmapiUserConfig.swift",
                "Models/ProbeLoadOrder.swift",
                "Models/ProbeLoadBreakdown.swift",
                "Models/ProbeLoadComparison.swift",
                "Models/ModImpactSample.swift",
                "Models/ModImpactHistory.swift",
                "Models/ModImpact.swift",
                "Models/ModImpactFormat.swift",
                "Models/GmcmCapture.swift",
                "Models/GmcmModOptions+Layout.swift",
                "Models/GmcmModOptions+Defaults.swift",
                "Models/GmcmCaptureArchive.swift",
                "Models/GmcmConfigMerge.swift",
                "Models/ModConflictVerdictsStore.swift",
                "Models/ModGridCardValues.swift",
                "Models/ModDetailPager.swift",
                "Models/ModListKeyStep.swift",
                "Models/ModListSelection.swift",
                "Models/ModGroups.swift",
                "Models/KeybindFamilyFile.swift",
                "Models/ModGroupSections.swift",
                "Models/KeyboardShortcutCatalog.swift",
                "Models/CompatibilityResolution.swift",
                "Models/ModDetailCache.swift",
                "Models/ModDetailState.swift",
                "Models/ModDetailRefresh.swift",
                "Models/NexusModIdentity.swift",
                "Models/ModShareContent.swift",
                "Models/UpdateCheckPolicy.swift",
                "Models/AppReleaseCheck.swift",
                "Models/InstallReport.swift",
                "Models/ModDependencyParser.swift",
                "Models/DependencyTree.swift",
                "Models/SmapiLogDiagnostics.swift",
                "Models/SmapiWarningDigest.swift",
                "Models/LogNoise.swift",
                "Models/LogBudget.swift",
                "Models/SmapiHealthFold.swift",
                "Models/ModErrorHistory.swift",
                "Models/ModErrorHistoryStore.swift",
                "Models/ModAnomaly.swift",
                "Models/ModHealthChecklist.swift",
                "Models/ModProblemKinds.swift",
                "Models/ModCompatibility.swift",
                "Models/ModCompatibilityStore.swift",
                "Models/ModPlatformWarnings.swift",
                "Models/ModConfigWriteGuard.swift",
                "Models/ModRemovalPurge.swift",
                "Models/ModFolderRename.swift",
                "Models/ModFolderBulkMove.swift",
                "Models/ModTrash.swift",
                "Models/ModTrashSelection.swift",
                "Models/ModTrash+Quarantine.swift",
                "Models/SettingsSectionOrder.swift",
                "Models/NexusArchiveStore.swift",
                "Models/NexusArchiveGroups.swift",
                "Models/ConfigLabelResolver.swift",
                "Models/MaintenanceInventory.swift",
                "Models/MaintenanceDiskReader.swift",
                "Models/MaintenanceState.swift",
                "Models/PathoschildCompatibilityList.swift",
                "Models/PathoschildNexusIndex.swift",
                "Models/MissingDependencies.swift",
                "Models/DependencyVersionCheck.swift",
                "Extensions/SmapiUniqueId.swift",
                "Models/ModDuplicateIndex.swift",
                "Models/ManifestJSON.swift",
                "Models/BisectionEvidence.swift",
                "Models/BisectionSession.swift",
                "Models/DiagnosticsStripStatus.swift",
                "Models/BisectionSnapshot.swift",
                "Models/ModFocusResolver.swift",
                "Models/TabChangePlan.swift",
                "Models/NavigationHistory.swift",
                "Models/DetailArrival.swift",
                "Models/TranslationDiffCache.swift",
                "Models/LogEntry.swift",
                "Models/SmapiLogParser.swift",
                "Models/LoggedOnceError.swift",
                "Models/StardropiumMemoryReport.swift",
                "Models/ContentPatcherPacks.swift",
                "Models/ContentPatcherLoadTargets.swift",
                "Models/ConfigMenuCoverage.swift",
                "Models/SloOptimizerConfig.swift",
                "Models/SloDiagnosticContract.swift",
                "Models/PerformanceDiagnosticKind.swift",
                "Models/DiagnosticModToggle.swift",
                "Models/SloDiagnosticTransaction.swift",
                "Models/SloDiagnosticLog.swift",
                "Models/SloDiagnosticReport.swift",
                "Models/SloDiagnosticSources.swift",
                "Models/SloDiagnosticExclusion.swift",
                "Models/SloDiagnosticPresentation.swift",
                "Stores/SloDiagnosticSessionStore.swift",
                "Stores/SloDiagnosticSessionStore+Completion.swift",
                "Models/DroppedContentRecognizer.swift",
                "Models/TranslationBackupFinder.swift",
                "Models/TranslationTokens.swift",
                "Models/I18nFileDecoder.swift",
                "Models/I18nOutline.swift",
                "Models/UpdateKeyDelta.swift",
                "Models/UpdateCount.swift",
                "Models/UpdateCheckVerdict.swift",
                "Models/PendingModUpdates.swift",
                "Models/KeyRenameMatcher.swift",
                "Models/ModUpdateKeyDeltaStore.swift",
                "Models/RenameReport.swift",
                "Models/I18nLenientParser.swift",
                "Models/I18nLocaleResolver.swift",
                "Models/TranslationCoverage.swift",
                "Models/TranslationDiffGroups.swift",
                "Models/TranslationFreshness.swift",
                "Models/TranslationBaseline.swift",
                "Models/TranslationBatchPlanner.swift",
                "Models/TranslationBaselineRules.swift",
                "Services/Nexus/NexusUpdateChecker.swift",
                "Models/NexusUpdateConsolidation.swift",
                "Models/NexusFallbackCheck.swift",
                "Models/NexusPageState.swift",
                "Models/NexusPageStateStore.swift",
                "Models/NexusResume.swift",
                "Models/NexusUpdateCheck.swift",
                "Models/NexusCategoryResolver.swift",
                "Models/NexusDownloadFlow.swift",
                "Models/NexusUpdateGroups.swift",
                "Models/NexusInstallIdRecording.swift",
                "Models/NexusIdLearning.swift",
                "Models/ModVersionAnchor.swift",
                "Models/ModVersionAnchorRules.swift",
                "Models/AffirmedUpdates.swift",
                "Models/ModFolderCollision.swift",
                "Models/ManifestRepair.swift",
                "Models/ModVersionAnchorStore.swift",
                "Models/InstalledModRegistry.swift",
                "Services/SMAPI/SmapiUpdateClient.swift",
                "Models/SmapiUpdateRequest.swift",
                "Models/SmapiUpdateResponse.swift",
                "Models/SmapiVerdicts.swift",
                "Models/ManifestFields.swift",
                "Models/ManifestVersionReader.swift",
                "Models/SaveTree.swift",
                "Models/OSJunk.swift",
                "Models/PreservedModData.swift",
                "Models/ModFileFingerprint.swift",
                "Models/NexusFileManifest.swift",
                "Models/NexusLegacyFileManifest.swift",
                "Models/AuthorFileIndex.swift",
                "Models/UpdateFileTriage.swift",
                "Models/LegacyFileCleanup.swift",
                "Models/ModHistory.swift",
                "Models/NexusFileManifestFetcher.swift",
                "Models/NexusArchiveIntegrity.swift",
                "Models/UpdateTriageSession.swift",
                "Models/LegacyCleanupSession.swift",
                "Models/ModHistoryRecorder.swift",
                "Models/TranslationOriginalsRebase.swift",
                "Models/SmapiBlacklist.swift",
                "Models/SmapiLocalMetadata.swift",
                "Models/SmapiBlacklistScan.swift",
                "Models/ModsFolderSizer.swift",
                "Models/FolderArchive.swift",
                "Stores/FolderArchiveStore.swift",
                "Models/LastUpdateAge.swift",
                "Models/FavoriteResolution.swift",
                "Models/BlacklistResolution.swift",
                "Models/ModDependencyStatus.swift",
                "Models/DependencyFix.swift",
                "Models/ModSetOperations.swift",
                "Models/ArchiveDropRefusal.swift",
                "Models/CoreModStatus.swift",
                "Models/ModListFilters.swift",
                "Models/ModTableSort.swift",
                "Models/XMLEntities.swift",
                "Localization/L10n.swift",
                "Localization/L10n+SaveDetail.swift",
                "Localization/L10nResolver.swift",
                "Design/AppDesignCore.swift",
                "Design/ContrastChecker.swift",
                "Models/OrderedJSONWriter.swift",
                "Models/TranslationTokenCheck.swift",
                "Models/TranslationComponentResolver.swift",
                "Models/TranslationDocument.swift",
                "Models/TranslationFileStore.swift",
                "Models/TranslationWaiver.swift",
                "Models/LzxdBitstream.swift",
                "Models/LzxdWindow.swift",
                "Models/LzxdTree.swift",
                "Models/LzxdDecoder.swift",
                "Models/XnbContainer.swift",
                "Models/XnbStringDictionaryReader.swift",
                "Models/XnbSchema.swift",
                "Models/XnbTypedReader.swift",
                "Models/XnbSchemas+Objects.swift",
                "Models/GameCatalog.swift",
                "Models/XnbTexture.swift",
                "Models/PngTexture.swift",
                "Models/ItemIconSheets.swift",
                "Models/ContentPatcherObjects.swift",
                "Models/ModObjectsMemory.swift",
                "Models/GlossaryBuilder.swift",
                "Models/Glossary.swift",
                "Models/GlossaryStore.swift",
                "Models/LocalLLMEndpoint.swift",
                "Models/LocalLLMClient.swift",
                "Models/LocalModelAdvisor.swift",
                "Models/OllamaCapabilities.swift",
                "Models/TranslationLot.swift",
                "Models/TranslationLotPickerScope.swift",
                "Models/TranslationLotImport.swift",
                "Models/TranslationLotMerge.swift",
                "Models/TranslationLotArchive.swift",
                "Models/TokenShield.swift",
                "Models/DeepLClient.swift",
                "Models/TranslationEngine.swift",
                "Models/KeychainSecret.swift",
                "Models/DeepLDesktop.swift",
                "Models/TranslationFragment.swift",
                "Models/FolderDigest.swift",
                "Models/BackupBrowser.swift",
                "Models/ModProfile.swift",
                "Models/ProfileFactory.swift",
                "Models/ProfileDiagnostics.swift",
                "Models/ProfileApplyPlan.swift",
                "Models/ProfileApplyPreview.swift",
                "Models/ActivationHistory.swift",
                "Models/ProfileActivation.swift",
                "Models/ProfileConfigCapture.swift",
                "Models/ProfileRecovery.swift",
                "Models/ModRootResolver.swift",
                "Models/DiscoveryScoping.swift",
                "Models/DisabledModsCleanup.swift",
                "Models/ProfileApplyJournal.swift",
                "Models/GameLaunchGate.swift",
                "Models/ModUpdateSnoozer.swift",
                "Models/ProfileTranslationCoverage.swift",
                "Models/TranslationWorklist.swift",
                "Models/ConfigBackupBrowser.swift",
                "Models/ConfigBackupComparison.swift",
                "Models/TranslationCoverageCache.swift",
                "Models/DownloadProgress.swift",
                "Models/FileRecovery.swift",
                "Models/TranslationRecoveryDiff.swift",
                "Models/ProfileConfigStore.swift",
                "Models/ProfileConfigOverview.swift",
                "Models/ConfigJSONTree.swift",
                "Models/ConfigJSONMerge.swift",
                "Models/ConfigJSONDiff.swift",
                "Models/ContentPackConfigSchema.swift",
                "Models/ContentPackI18n.swift",
                "Models/ConfigEditorModel.swift",
                "Models/GmcmOptions.swift",
                "Models/DotNetMetadata.swift",
                "Models/DotNetAssemblyOptions.swift",
                "Models/HiddenCodeDependencies.swift",
                "Extensions/ModConfigFiles.swift",
                "Models/HomeAttention.swift",
                "Models/HomeAgenda.swift",
                "Models/KeybindGrammar.swift",
                "Models/KeybindFamilyGuess.swift",
                "Models/KeybindScanner.swift",
                "Models/KeybindContexts.swift",
                "Models/KeybindScanner+Annotation.swift",
                "Models/KeybindScanner+Classify.swift",
                "Models/KeybindScanner+Relay.swift",
                "Models/GameControlDefaults.swift",
                "Models/GameControlPreferences.swift",
                "Models/KeybindReportExport.swift",
                "Models/ModlistReport.swift",
                "Models/MacKeyboardGeometry.swift",
                "Models/KeybindDevicePlacement.swift",
                "Models/KeybindOverview.swift",
                "Models/KeybindPlanner.swift",
                "Models/HelpGuide.swift",
                "Models/BugReportLink.swift",
                "Models/KeybindPlanWriter.swift",
                "Models/MacKeyCodeMap.swift",
                "Models/SavePlayerFields.swift",
                "Models/SaveDocument.swift",
                "Models/SaveContents.swift",
                "Models/SaveDocument+Inventory.swift",
                "Models/SaveDocument+Chests.swift",
                "Models/SaveChest.swift",
                "Models/SaveChestListing.swift",
                "Models/SaveDocument+Farmer.swift",
                "Models/PureBinarySave+Editing.swift",
                "Models/SaveSkills.swift",
                "Models/SaveFarmerSheet.swift",
                "Models/SaveHeroPortrait.swift",
                "Models/SaveGameFields.swift",
                "Models/SaveFarmerPalette.swift",
                "Services/Saves/SaveFarmNameResolver.swift",
                "Models/HealthIssue.swift",
                "Models/SmapiLogSource.swift",
                "Models/HealthIssueResolver.swift",
                "Models/HealthSuggestion.swift",
                "Models/BackupRetentionSummary.swift",
                "Models/ConfigBackupSoleCopy.swift",
                "Models/ConfigRestoreWhileRunning.swift",
                "Models/ConfigSecretField.swift",
                "Models/AppSupportMigration.swift",
                "Models/AppSupport.swift",
                "Models/DefaultsMigration.swift",
                "Models/FrenchCoveragePass.swift",
                "Models/TranslationTarget.swift",
                "Models/TranslationBatchRun.swift",
                "Models/TranslationAssistFailure.swift",
                "Models/DepositIdentity.swift",
                "Models/TranslationPresence.swift",
                "Models/ModListScoping.swift",
                "Stores/InstalledModRegistryStore.swift",
                "Models/CustomAvatarStaging.swift",
                "Stores/FilePicking.swift",
                "Stores/ImagePicking.swift",
                "Stores/GameEnvironmentStore.swift",
                "Stores/LocalizationStore.swift",
                "Stores/NexusMetadataStore.swift",
                "Stores/SavesStore.swift",
                "Stores/LogStore.swift",
                "Stores/SmapiHealthStore.swift",
                "Stores/ErrorHistoryStore.swift",
                "Stores/DiscoveryStore.swift",
                "Stores/AlertStore.swift",
                "Stores/MaintenanceStore.swift",
                "Stores/ProfileStore.swift",
                "Models/ProfileAnomaly.swift",
                "Stores/TranslationHubStore.swift",
                "Stores/ProfileTranslationStore.swift",
                "Stores/ModUpdateStore.swift",
                "Stores/MissingDependencyStore.swift",
                "Stores/NexusAccountStore.swift",
                "Stores/NexusDownloadStore.swift",
                "Stores/NavigationStore.swift",
                "Stores/SaveEditSession.swift",
                "Stores/NavigationStore+Settings.swift",
                "Stores/NavigationStore+Backups.swift",
                "Stores/NavigationStore+Segments.swift",
                "Stores/ScanStore.swift",
                "Models/DetailTab.swift",
                "Models/TranslationDiffFilter.swift",
                "Models/ModScanner.swift",
                "Models/ModFolderTraversal.swift",
                "Models/ModPresence.swift",
                "Models/ProbeBundle.swift",
                "Models/AppExtensions.swift",
                "Models/AuthorRenamedMod.swift",
                "Models/UpdateAlreadyInstalled.swift",
                "Models/ModFolderPaths.swift",
                "Models/TranslationUpdate.swift",
                "Models/DependencyIndex.swift",
                "Models/TogglePlan.swift",
                "Models/DisabledModsMigration.swift",
                "Models/SaveFingerprint.swift",
                "Models/SaveFootprintEntries.swift",
                "Models/SavePausedReactivation.swift",
                "Models/SaveAbsentModsRemoval.swift",
                "Stores/SaveFingerprintPauseStore.swift",
                "Stores/ActivationHistoryStore.swift",
                "Stores/SaveFingerprintScanCache.swift",
                "Stores/SaveAbsentModsStore.swift",
                "Stores/SaveCleanupStore.swift",
                "Stores/ProbePerformanceStore.swift",
                "Stores/ModGroupStore.swift",
                "Stores/KeybindFamilyStore.swift",
                "Stores/KeybindPlanService.swift",
                "Stores/KeybindPlanService+Outcome.swift",
                "Stores/SessionEnvironmentStore.swift",
                "Stores/ContentPatcherLoadIndex.swift",
                "Stores/ModImpactStore.swift",
                "Models/ChangelogExcerpt.swift",
            ],
            swiftSettings: [.swiftLanguageMode(.v6)]
        ),
        .testTarget(
            name: "PureBinarySaveTests",
            dependencies: ["StarHubCore"],
            path: "Tests/PureBinarySaveTests"
        ),
        .testTarget(
            name: "ModProblemKindsTests",
            dependencies: ["StarHubCore"],
            path: "Tests/ModProblemKindsTests"
        ),
        .testTarget(
            name: "OnboardingStepTests",
            dependencies: ["StarHubCore"],
            path: "Tests/OnboardingStepTests"
        ),
        .testTarget(
            name: "SmapiBlacklistTests",
            dependencies: ["StarHubCore"],
            path: "Tests/SmapiBlacklistTests"
        ),
        .testTarget(
            name: "ChangelogExcerptTests",
            dependencies: ["StarHubCore"],
            path: "Tests/ChangelogExcerptTests"
        ),
        .testTarget(
            name: "SaveFingerprintTests",
            dependencies: ["StarHubCore"],
            path: "Tests/SaveFingerprintTests"
        ),
        .testTarget(
            name: "PreservedModDataTests",
            dependencies: ["StarHubCore"],
            path: "Tests/PreservedModDataTests"
        ),
        .testTarget(
            name: "UpdateTriageTests",
            dependencies: ["StarHubCore"],
            path: "Tests/UpdateTriageTests",
            exclude: ["Fixtures", "make_triage_fixtures.py"]
        ),
        .testTarget(
            name: "LocalizationStoreTests",
            dependencies: ["StarHubCore"],
            path: "Tests/LocalizationStoreTests"
        ),
        .testTarget(
            name: "AlertStoreTests",
            dependencies: ["StarHubCore"],
            path: "Tests/AlertStoreTests"
        ),
        .testTarget(
            name: "NavigationStoreTests",
            dependencies: ["StarHubCore"],
            path: "Tests/NavigationStoreTests"
        ),
        .testTarget(
            name: "ScanStoreTests",
            dependencies: ["StarHubCore"],
            path: "Tests/ScanStoreTests"
        ),
        .testTarget(
            name: "ModScannerTests",
            dependencies: ["StarHubCore"],
            path: "Tests/ModScannerTests"
        ),
        .testTarget(
            name: "ManifestRepairTests",
            dependencies: ["StarHubCore"],
            path: "Tests/ManifestRepairTests"
        ),
        .testTarget(
            name: "DependencyIndexTests",
            dependencies: ["StarHubCore"],
            path: "Tests/DependencyIndexTests"
        ),
        .testTarget(
            name: "TogglePlanTests",
            dependencies: ["StarHubCore"],
            path: "Tests/TogglePlanTests"
        ),
        .testTarget(
            name: "ModDetailStateTests",
            dependencies: ["StarHubCore"],
            path: "Tests/ModDetailStateTests"
        ),
        .testTarget(
            name: "ModDetailRefreshTests",
            dependencies: ["StarHubCore"],
            path: "Tests/ModDetailRefreshTests"
        ),
        .testTarget(
            name: "NexusModIdentityTests",
            dependencies: ["StarHubCore"],
            path: "Tests/NexusModIdentityTests"
        ),
        .testTarget(
            name: "NexusMetadataStoreTests",
            dependencies: ["StarHubCore"],
            path: "Tests/NexusMetadataStoreTests"
        ),
        .testTarget(
            name: "DisabledModsMigrationTests",
            dependencies: ["StarHubCore"],
            path: "Tests/DisabledModsMigrationTests"
        ),
        .testTarget(
            name: "FrenchCoveragePassTests",
            dependencies: ["StarHubCore"],
            path: "Tests/FrenchCoveragePassTests"
        ),
        .testTarget(
            name: "TranslationTargetTests",
            dependencies: ["StarHubCore"],
            path: "Tests/TranslationTargetTests"
        ),
        .testTarget(
            name: "TranslationBatchRunTests",
            dependencies: ["StarHubCore"],
            path: "Tests/TranslationBatchRunTests"
        ),
        .testTarget(
            name: "DepositIdentityTests",
            dependencies: ["StarHubCore"],
            path: "Tests/DepositIdentityTests"
        ),
        .testTarget(
            name: "TranslationPresenceTests",
            dependencies: ["StarHubCore"],
            path: "Tests/TranslationPresenceTests"
        ),
        .testTarget(
            name: "ModListScopingTests",
            dependencies: ["StarHubCore"],
            path: "Tests/ModListScopingTests"
        ),
        .testTarget(
            name: "InstalledModRegistryStoreTests",
            dependencies: ["StarHubCore"],
            path: "Tests/InstalledModRegistryStoreTests"
        ),
        .testTarget(
            name: "ProfileApplyJournalTests",
            dependencies: ["StarHubCore"],
            path: "Tests/ProfileApplyJournalTests"
        ),
        .testTarget(
            name: "ProfileActivationTests",
            dependencies: ["StarHubCore"],
            path: "Tests/ProfileActivationTests"
        ),
        .testTarget(
            name: "ProfileConfigCaptureTests",
            dependencies: ["StarHubCore"],
            path: "Tests/ProfileConfigCaptureTests"
        ),
        .testTarget(
            name: "ProfileRecoveryTests",
            dependencies: ["StarHubCore"],
            path: "Tests/ProfileRecoveryTests"
        ),
        .testTarget(
            name: "ModRootResolverTests",
            dependencies: ["StarHubCore"],
            path: "Tests/ModRootResolverTests"
        ),
        .testTarget(
            name: "DiscoveryScopingTests",
            dependencies: ["StarHubCore"],
            path: "Tests/DiscoveryScopingTests"
        ),
        .testTarget(
            name: "DisabledModsCleanupTests",
            dependencies: ["StarHubCore"],
            path: "Tests/DisabledModsCleanupTests"
        ),
        .testTarget(
            name: "GameLaunchGateTests",
            dependencies: ["StarHubCore"],
            path: "Tests/GameLaunchGateTests"
        ),
        .testTarget(
            name: "ModUpdateSnoozerTests",
            dependencies: ["StarHubCore"],
            path: "Tests/ModUpdateSnoozerTests"
        ),
        .testTarget(
            name: "ModFolderCollisionTests",
            dependencies: ["StarHubCore"],
            path: "Tests/ModFolderCollisionTests"
        ),
        .testTarget(
            name: "AffirmedUpdatesTests",
            dependencies: ["StarHubCore"],
            path: "Tests/AffirmedUpdatesTests"
        ),
        .testTarget(
            name: "TranslationWaiverTests",
            dependencies: ["StarHubCore"],
            path: "Tests/TranslationWaiverTests"
        ),
        .testTarget(
            name: "ModCatalogTests",
            dependencies: ["StarHubCore"],
            path: "Tests/ModCatalogTests"
        ),
        .testTarget(
            name: "TranslationFileStoreTests",
            dependencies: ["StarHubCore"],
            path: "Tests/TranslationFileStoreTests"
        ),
        .testTarget(
            name: "TranslationDocumentTests",
            dependencies: ["StarHubCore"],
            path: "Tests/TranslationDocumentTests"
        ),
        .testTarget(
            name: "TranslationComponentResolverTests",
            dependencies: ["StarHubCore"],
            path: "Tests/TranslationComponentResolverTests"
        ),
        .testTarget(
            name: "TranslationTokenCheckTests",
            dependencies: ["StarHubCore"],
            path: "Tests/TranslationTokenCheckTests"
        ),
        .testTarget(
            name: "OrderedJSONWriterTests",
            dependencies: ["StarHubCore"],
            path: "Tests/OrderedJSONWriterTests"
        ),
        .testTarget(
            name: "KeybindTests",
            dependencies: ["StarHubCore"],
            path: "Tests/KeybindTests"
        ),
        .testTarget(
            name: "HelpGuideTests",
            dependencies: ["StarHubCore"],
            path: "Tests/HelpGuideTests"
        ),
        .testTarget(
            name: "ModConfigBackupManagerTests",
            dependencies: ["StarHubCore"],
            path: "Tests/ModConfigBackupManagerTests"
        ),
        .testTarget(
            name: "ModInstallBackupManagerTests",
            dependencies: ["StarHubCore"],
            path: "Tests/ModInstallBackupManagerTests"
        ),
        .testTarget(
            name: "ModZipInstallerTests",
            dependencies: ["StarHubCore"],
            path: "Tests/ModZipInstallerTests"
        ),
        .testTarget(
            name: "UpdateKeySnapshotTests",
            dependencies: ["StarHubCore"],
            path: "Tests/UpdateKeySnapshotTests"
        ),
        .testTarget(
            name: "UpdateKeyDeltaTests",
            dependencies: ["StarHubCore"],
            path: "Tests/UpdateKeyDeltaTests"
        ),
        .testTarget(
            name: "KeyRenameMatcherTests",
            dependencies: ["StarHubCore"],
            path: "Tests/KeyRenameMatcherTests"
        ),
        .testTarget(
            name: "ModUpdateKeyDeltaStoreTests",
            dependencies: ["StarHubCore"],
            path: "Tests/ModUpdateKeyDeltaStoreTests"
        ),
        .testTarget(
            name: "RenameReportTests",
            dependencies: ["StarHubCore"],
            path: "Tests/RenameReportTests"
        ),
        .testTarget(
            name: "LastUpdateAgeTests",
            dependencies: ["StarHubCore"],
            path: "Tests/LastUpdateAgeTests"
        ),
        .testTarget(
            name: "ProfileNotesTests",
            dependencies: ["StarHubCore"],
            path: "Tests/ProfileNotesTests"
        ),
        .testTarget(
            name: "I18nOutlineTests",
            dependencies: ["StarHubCore"],
            path: "Tests/I18nOutlineTests"
        ),
        .testTarget(
            name: "I18nDecodingTests",
            dependencies: ["StarHubCore"],
            path: "Tests/I18nDecodingTests"
        ),
        .testTarget(
            name: "TranslationTokenTests",
            dependencies: ["StarHubCore"],
            path: "Tests/TranslationTokenTests"
        ),
        .testTarget(
            name: "TranslationBackupTests",
            dependencies: ["StarHubCore"],
            path: "Tests/TranslationBackupTests"
        ),
        .testTarget(
            name: "DroppedContentTests",
            dependencies: ["StarHubCore"],
            path: "Tests/DroppedContentTests"
        ),
        .testTarget(
            name: "SmapiInstallerLimitsTests",
            dependencies: ["StarHubCore"],
            path: "Tests/SmapiInstallerLimitsTests"
        ),
        .testTarget(
            name: "SmapiInstallerInvocationTests",
            dependencies: ["StarHubCore"],
            path: "Tests/SmapiInstallerInvocationTests"
        ),

        .testTarget(
            name: "ChildProcessEnvironmentTests",
            dependencies: ["StarHubCore"],
            path: "Tests/ChildProcessEnvironmentTests"
        ),
        .testTarget(
            name: "SmapiInstallMarkerTests",
            dependencies: ["StarHubCore"],
            path: "Tests/SmapiInstallMarkerTests"
        ),
        .testTarget(
            name: "ModFolderRepairerTests",
            dependencies: ["StarHubCore"],
            path: "Tests/ModFolderRepairerTests"
        ),
        .testTarget(
            name: "SaveManagerTests",
            dependencies: ["StarHubCore"],
            path: "Tests/SaveManagerTests"
        ),
        .testTarget(
            name: "NexusDownloadTests",
            dependencies: ["StarHubCore"],
            path: "Tests/NexusDownloadTests"
        ),
        .testTarget(
            name: "NexusDownloadQueueTests",
            dependencies: ["StarHubCore"],
            path: "Tests/NexusDownloadQueueTests"
        ),
        .testTarget(
            name: "NexusRateLimitTests",
            dependencies: ["StarHubCore"],
            path: "Tests/NexusRateLimitTests"
        ),
        .testTarget(
            name: "ManifestlessInstallerTests",
            dependencies: ["StarHubCore"],
            path: "Tests/ManifestlessInstallerTests"
        ),
        .testTarget(
            name: "NexusArchiveNameTests",
            dependencies: ["StarHubCore"],
            path: "Tests/NexusArchiveNameTests"
        ),
        .testTarget(
            name: "ManifestlessArchiveTests",
            dependencies: ["StarHubCore"],
            path: "Tests/ManifestlessArchiveTests"
        ),
        .testTarget(
            name: "InstalledTranslationTests",
            dependencies: ["StarHubCore"],
            path: "Tests/InstalledTranslationTests"
        ),
        .testTarget(
            name: "NexusModSearchTests",
            dependencies: ["StarHubCore"],
            path: "Tests/NexusModSearchTests"
        ),
        .testTarget(
            name: "NexusAccountTests",
            dependencies: ["StarHubCore"],
            path: "Tests/NexusAccountTests"
        ),
        .testTarget(
            name: "NexusQuotaTests",
            dependencies: ["StarHubCore"],
            path: "Tests/NexusQuotaTests"
        ),
        .testTarget(
            name: "ParseNexusIdTests",
            dependencies: ["StarHubCore"],
            path: "Tests/ParseNexusIdTests"
        ),
        .testTarget(
            name: "ManifestVersionPatcherTests",
            dependencies: ["StarHubCore"],
            path: "Tests/ManifestVersionPatcherTests"
        ),
        .testTarget(
            name: "ModTagTests",
            dependencies: ["StarHubCore"],
            path: "Tests/ModTagTests"
        ),
        .testTarget(
            name: "DescriptionBlockTests",
            dependencies: ["StarHubCore"],
            path: "Tests/DescriptionBlockTests"
        ),
        .testTarget(
            name: "CompatibilityNoteTests",
            dependencies: ["StarHubCore"],
            path: "Tests/CompatibilityNoteTests"
        ),
        .testTarget(
            name: "ContentPatcherConflictsTests",
            dependencies: ["StarHubCore"],
            path: "Tests/ContentPatcherConflictsTests"
        ),
        .testTarget(
            name: "ModConflictVerdictsTests",
            dependencies: ["StarHubCore"],
            path: "Tests/ModConflictVerdictsTests"
        ),
        .testTarget(
            name: "PerformanceOverlapTests",
            dependencies: ["StarHubCore"],
            path: "Tests/PerformanceOverlapTests"
        ),
        .testTarget(
            name: "BenchmarkTests",
            dependencies: ["StarHubCore"],
            path: "Tests/BenchmarkTests"
        ),
        .testTarget(
            name: "ProbeFilesTests",
            dependencies: ["StarHubCore"],
            path: "Tests/ProbeFilesTests",
            exclude: ["Fixtures", "make_fixtures.py", "make_gmcm_fixture.py", "make_impact_fixture.py", "make_texture_fixture.py"]
        ),
        .testTarget(
            name: "ModGridCardValuesTests",
            dependencies: ["StarHubCore"],
            path: "Tests/ModGridCardValuesTests"
        ),
        .testTarget(
            name: "CompatibilityResolutionTests",
            dependencies: ["StarHubCore"],
            path: "Tests/CompatibilityResolutionTests"
        ),
        .testTarget(
            name: "KeyboardShortcutCatalogTests",
            dependencies: ["StarHubCore"],
            path: "Tests/KeyboardShortcutCatalogTests"
        ),
        .testTarget(
            name: "ModListKeyStepTests",
            dependencies: ["StarHubCore"],
            path: "Tests/ModListKeyStepTests"
        ),
        .testTarget(
            name: "ModDetailPagerTests",
            dependencies: ["StarHubCore"],
            path: "Tests/ModDetailPagerTests"
        ),
        .testTarget(
            name: "UpdateCheckPolicyTests",
            dependencies: ["StarHubCore"],
            path: "Tests/UpdateCheckPolicyTests"
        ),
        .testTarget(
            name: "AppReleaseCheckTests",
            dependencies: ["StarHubCore"],
            path: "Tests/AppReleaseCheckTests"
        ),
        .testTarget(
            name: "InstallReportTests",
            dependencies: ["StarHubCore"],
            path: "Tests/InstallReportTests"
        ),
        .testTarget(
            name: "ModConflictVerdictsStoreTests",
            dependencies: ["StarHubCore"],
            path: "Tests/ModConflictVerdictsStoreTests"
        ),
        .testTarget(
            name: "ModDependencyParserTests",
            dependencies: ["StarHubCore"],
            path: "Tests/ModDependencyParserTests"
        ),
        .testTarget(
            name: "DependencyTreeTests",
            dependencies: ["StarHubCore"],
            path: "Tests/DependencyTreeTests"
        ),
        .testTarget(
            name: "SmapiLogDiagnosticsTests",
            dependencies: ["StarHubCore"],
            path: "Tests/SmapiLogDiagnosticsTests"
        ),
        .testTarget(
            name: "TranslationDiffCacheTests",
            dependencies: ["StarHubCore"],
            path: "Tests/TranslationDiffCacheTests"
        ),
        .testTarget(
            name: "NavigationHistoryTests",
            dependencies: ["StarHubCore"],
            path: "Tests/NavigationHistoryTests"
        ),
        .testTarget(
            name: "DetailArrivalTests",
            dependencies: ["StarHubCore"],
            path: "Tests/DetailArrivalTests"
        ),
        .testTarget(
            name: "TabChangePlanTests",
            dependencies: ["StarHubCore"],
            path: "Tests/TabChangePlanTests"
        ),
        .testTarget(
            name: "NexusDownloadStoreTests",
            dependencies: ["StarHubCore"],
            path: "Tests/NexusDownloadStoreTests"
        ),
        .testTarget(
            name: "NexusAccountStoreTests",
            dependencies: ["StarHubCore"],
            path: "Tests/NexusAccountStoreTests"
        ),
        .testTarget(
            name: "ModUpdateStoreTests",
            dependencies: ["StarHubCore"],
            path: "Tests/ModUpdateStoreTests"
        ),
        .testTarget(
            name: "ProfileTranslationStoreTests",
            dependencies: ["StarHubCore"],
            path: "Tests/ProfileTranslationStoreTests"
        ),
        .testTarget(
            name: "TranslationHubStoreTests",
            dependencies: ["StarHubCore"],
            path: "Tests/TranslationHubStoreTests"
        ),
        .testTarget(
            name: "ProfileStoreTests",
            dependencies: ["StarHubCore"],
            path: "Tests/ProfileStoreTests"
        ),
        .testTarget(
            name: "MaintenanceStoreTests",
            dependencies: ["StarHubCore"],
            path: "Tests/MaintenanceStoreTests"
        ),
        .testTarget(
            name: "DiscoveryStoreTests",
            dependencies: ["StarHubCore"],
            path: "Tests/DiscoveryStoreTests"
        ),
        .testTarget(
            name: "ErrorHistoryStoreTests",
            dependencies: ["StarHubCore"],
            path: "Tests/ErrorHistoryStoreTests"
        ),
        .testTarget(
            name: "SmapiHealthStoreTests",
            dependencies: ["StarHubCore"],
            path: "Tests/SmapiHealthStoreTests"
        ),
        .testTarget(
            name: "LogStoreTests",
            dependencies: ["StarHubCore"],
            path: "Tests/LogStoreTests"
        ),
        .testTarget(
            name: "SmapiHealthFoldTests",
            dependencies: ["StarHubCore"],
            path: "Tests/SmapiHealthFoldTests"
        ),
        .testTarget(
            name: "ModFolderTraversalTests",
            dependencies: ["StarHubCore"],
            path: "Tests/ModFolderTraversalTests"
        ),
        .testTarget(
            name: "ModPresenceTests",
            dependencies: ["StarHubCore"],
            path: "Tests/ModPresenceTests"
        ),
        .testTarget(
            name: "SloDiagnosticTests",
            dependencies: ["StarHubCore"],
            path: "Tests/SloDiagnosticTests"
        ),
        .testTarget(
            name: "SloDiagnosticStoreTests",
            dependencies: ["StarHubCore"],
            path: "Tests/SloDiagnosticStoreTests"
        ),
        .testTarget(
            name: "MissingDependenciesTests",
            dependencies: ["StarHubCore"],
            path: "Tests/MissingDependenciesTests"
        ),
        .testTarget(
            name: "UpdateCountTests",
            dependencies: ["StarHubCore"],
            path: "Tests/UpdateCountTests"
        ),
        .testTarget(
            name: "PendingModUpdatesTests",
            dependencies: ["StarHubCore"],
            path: "Tests/PendingModUpdatesTests"
        ),
        .testTarget(
            name: "LogBudgetTests",
            dependencies: ["StarHubCore"],
            path: "Tests/LogBudgetTests"
        ),
        .testTarget(
            name: "LogNoiseTests",
            dependencies: ["StarHubCore"],
            path: "Tests/LogNoiseTests"
        ),
        .testTarget(
            name: "ModErrorHistoryTests",
            dependencies: ["StarHubCore"],
            path: "Tests/ModErrorHistoryTests"
        ),
        .testTarget(
            name: "DesignSystemTests",
            dependencies: ["StarHubCore"],
            path: "Tests/DesignSystemTests"
        ),
        .testTarget(
            name: "BisectionEvidenceTests",
            dependencies: ["StarHubCore"],
            path: "Tests/BisectionEvidenceTests"
        ),
        .testTarget(
            name: "LogAttributionTests",
            dependencies: ["StarHubCore"],
            path: "Tests/LogAttributionTests"
        ),
        .testTarget(
            name: "ManifestJSONTests",
            dependencies: ["StarHubCore"],
            path: "Tests/ManifestJSONTests"
        ),
        .testTarget(
            name: "BisectionSessionTests",
            dependencies: ["StarHubCore"],
            path: "Tests/BisectionSessionTests"
        ),
        .testTarget(
            name: "ActivationHistoryTests",
            dependencies: ["StarHubCore"],
            path: "Tests/ActivationHistoryTests"
        ),
        .testTarget(
            name: "BisectionSnapshotTests",
            dependencies: ["StarHubCore"],
            path: "Tests/BisectionSnapshotTests"
        ),
        .testTarget(
            name: "ModFocusResolverTests",
            dependencies: ["StarHubCore"],
            path: "Tests/ModFocusResolverTests"
        ),
        .testTarget(
            name: "SmapiLocalMetadataTests",
            dependencies: ["StarHubCore"],
            path: "Tests/SmapiLocalMetadataTests"
        ),
        .testTarget(
            name: "NexusModStatsTests",
            dependencies: ["StarHubCore"],
            path: "Tests/NexusModStatsTests"
        ),
        .testTarget(
            name: "NexusEndorsementTests",
            dependencies: ["StarHubCore"],
            path: "Tests/NexusEndorsementTests"
        ),
        .testTarget(
            name: "ModListSelectionTests",
            dependencies: ["StarHubCore"],
            path: "Tests/ModListSelectionTests"
        ),
        .testTarget(
            name: "ModListFiltersTests",
            dependencies: ["StarHubCore"],
            path: "Tests/ModListFiltersTests"
        ),
        .testTarget(
            name: "ModDependencyStatusTests",
            dependencies: ["StarHubCore"],
            path: "Tests/ModDependencyStatusTests"
        ),
        .testTarget(
            name: "ModAnomalyTests",
            dependencies: ["StarHubCore"],
            path: "Tests/ModAnomalyTests"
        ),
        .testTarget(
            name: "ModlistReportTests",
            dependencies: ["StarHubCore"],
            path: "Tests/ModlistReportTests"
        ),
        .testTarget(
            name: "PathoschildCompatibilityListTests",
            dependencies: ["StarHubCore"],
            path: "Tests/PathoschildCompatibilityListTests"
        ),
        .testTarget(
            name: "PathoschildNexusIndexTests",
            dependencies: ["StarHubCore"],
            path: "Tests/PathoschildNexusIndexTests"
        ),
        .testTarget(
            name: "ModRemovalPurgeTests",
            dependencies: ["StarHubCore"],
            path: "Tests/ModRemovalPurgeTests"
        ),
        .testTarget(
            name: "ModTrashSelectionTests",
            dependencies: ["StarHubCore"],
            path: "Tests/ModTrashSelectionTests"
        ),
        .testTarget(
            name: "ModGroupsTests",
            dependencies: ["StarHubCore"],
            path: "Tests/ModGroupsTests"
        ),
        .testTarget(
            name: "MaintenanceInventoryTests",
            dependencies: ["StarHubCore"],
            path: "Tests/MaintenanceInventoryTests"
        ),
        .testTarget(
            name: "ModConfigWriteGuardTests",
            dependencies: ["StarHubCore"],
            path: "Tests/ModConfigWriteGuardTests"
        ),
        .testTarget(
            name: "ModCompatibilityTests",
            dependencies: ["StarHubCore"],
            path: "Tests/ModCompatibilityTests"
        ),
        .testTarget(
            name: "FavoriteResolutionTests",
            dependencies: ["StarHubCore"],
            path: "Tests/FavoriteResolutionTests"
        ),
        .testTarget(
            name: "BlacklistResolutionTests",
            dependencies: ["StarHubCore"],
            path: "Tests/BlacklistResolutionTests"
        ),
        .testTarget(
            name: "FolderArchiveTests",
            dependencies: ["StarHubCore"],
            path: "Tests/FolderArchiveTests"
        ),
        .testTarget(
            name: "ModsFolderSizerTests",
            dependencies: ["StarHubCore"],
            path: "Tests/ModsFolderSizerTests"
        ),
        .testTarget(
            name: "OSJunkTests",
            dependencies: ["StarHubCore"],
            path: "Tests/OSJunkTests"
        ),
        .testTarget(
            name: "XMLEntitiesTests",
            dependencies: ["StarHubCore"],
            path: "Tests/XMLEntitiesTests"
        ),
        .testTarget(
            name: "SavesStoreTests",
            dependencies: ["StarHubCore"],
            path: "Tests/SavesStoreTests"
        ),
        .testTarget(
            name: "SaveTreeTests",
            dependencies: ["StarHubCore"],
            path: "Tests/SaveTreeTests"
        ),
        .testTarget(
            name: "ModListOrderTests",
            dependencies: ["StarHubCore"],
            path: "Tests/ModListOrderTests"
        ),
        .testTarget(
            name: "ModItemFlatteningTests",
            dependencies: ["StarHubCore"],
            path: "Tests/ModItemFlatteningTests"
        ),
        .testTarget(
            name: "InstalledModRegistryTests",
            dependencies: ["StarHubCore"],
            path: "Tests/InstalledModRegistryTests"
        ),
        .testTarget(
            name: "NexusUpdateConsolidationTests",
            dependencies: ["StarHubCore"],
            path: "Tests/NexusUpdateConsolidationTests"
        ),
        .testTarget(
            name: "NexusInstallIdRecordingTests",
            dependencies: ["StarHubCore"],
            path: "Tests/NexusInstallIdRecordingTests"
        ),
        .testTarget(
            name: "NexusIdentityCandidatesTests",
            dependencies: ["StarHubCore"],
            path: "Tests/NexusIdentityCandidatesTests"
        ),
        .testTarget(
            name: "NexusFallbackCheckTests",
            dependencies: ["StarHubCore"],
            path: "Tests/NexusFallbackCheckTests"
        ),
        .testTarget(
            name: "SmapiVerdictsTests",
            dependencies: ["StarHubCore"],
            path: "Tests/SmapiVerdictsTests"
        ),
        .testTarget(
            name: "NexusIdLearningTests",
            dependencies: ["StarHubCore"],
            path: "Tests/NexusIdLearningTests"
        ),
        .testTarget(
            name: "CustomAvatarStagingTests",
            dependencies: ["StarHubCore"],
            path: "Tests/CustomAvatarStagingTests"
        ),
        .testTarget(
            name: "NexusResumeTests",
            dependencies: ["StarHubCore"],
            path: "Tests/NexusResumeTests"
        ),
        .testTarget(
            name: "NexusUpdateCheckTests",
            dependencies: ["StarHubCore"],
            path: "Tests/NexusUpdateCheckTests"
        ),
        .testTarget(
            name: "NexusDownloadFlowTests",
            dependencies: ["StarHubCore"],
            path: "Tests/NexusDownloadFlowTests"
        ),
        .testTarget(
            name: "NexusCategoryResolverTests",
            dependencies: ["StarHubCore"],
            path: "Tests/NexusCategoryResolverTests"
        ),
        .testTarget(
            name: "ModVersionAnchorTests",
            dependencies: ["StarHubCore"],
            path: "Tests/ModVersionAnchorTests"
        ),
        .testTarget(
            name: "ModVersionAnchorRulesTests",
            dependencies: ["StarHubCore"],
            path: "Tests/ModVersionAnchorRulesTests"
        ),
        .testTarget(
            name: "ModVersionAnchorStoreTests",
            dependencies: ["StarHubCore"],
            path: "Tests/ModVersionAnchorStoreTests"
        ),
        .testTarget(
            name: "VersionCompareTests",
            dependencies: ["StarHubCore"],
            path: "Tests/VersionCompareTests"
        ),
        .testTarget(
            name: "SmapiUpdateClientTests",
            dependencies: ["StarHubCore"],
            path: "Tests/SmapiUpdateClientTests"
        ),
        .testTarget(
            name: "SmapiUpdateRequestTests",
            dependencies: ["StarHubCore"],
            path: "Tests/SmapiUpdateRequestTests"
        ),
        .testTarget(
            name: "ManifestFieldsTests",
            dependencies: ["StarHubCore"],
            path: "Tests/ManifestFieldsTests"
        ),
        .testTarget(
            name: "ManifestVersionReaderTests",
            dependencies: ["StarHubCore"],
            path: "Tests/ManifestVersionReaderTests"
        ),
        .testTarget(
            name: "SmapiUpdateResponseTests",
            dependencies: ["StarHubCore"],
            path: "Tests/SmapiUpdateResponseTests"
        ),
        .testTarget(
            name: "ConfigJSONTreeTests",
            dependencies: ["StarHubCore"],
            path: "Tests/ConfigJSONTreeTests"
        ),
        .testTarget(
            name: "ConfigJSONMergeTests",
            dependencies: ["StarHubCore"],
            path: "Tests/ConfigJSONMergeTests"
        ),
        .testTarget(
            name: "ConfigJSONDiffTests",
            dependencies: ["StarHubCore"],
            path: "Tests/ConfigJSONDiffTests"
        ),
        .testTarget(
            name: "ConfigEditorModelTests",
            dependencies: ["StarHubCore"],
            path: "Tests/ConfigEditorModelTests"
        ),
        .testTarget(
            name: "DotNetMetadataTests",
            dependencies: ["StarHubCore"],
            path: "Tests/DotNetMetadataTests"
        ),
        .testTarget(
            name: "HiddenCodeDependenciesTests",
            dependencies: ["StarHubCore"],
            path: "Tests/HiddenCodeDependenciesTests"
        ),
        .testTarget(
            name: "ContentPackConfigSchemaTests",
            dependencies: ["StarHubCore"],
            path: "Tests/ContentPackConfigSchemaTests"
        ),
        .testTarget(
            name: "I18nCoverageTests",
            dependencies: ["StarHubCore"],
            path: "Tests/I18nCoverageTests"
        ),
        .testTarget(
            name: "SmapiLogParserTests",
            dependencies: ["StarHubCore"],
            path: "Tests/SmapiLogParserTests"
        ),
        .testTarget(
            name: "ContentPatcherPacksTests",
            dependencies: ["StarHubCore"],
            path: "Tests/ContentPatcherPacksTests"
        ),
        .testTarget(
            name: "ConfigMenuCoverageTests",
            dependencies: ["StarHubCore"],
            path: "Tests/ConfigMenuCoverageTests"
        ),
        .testTarget(
            name: "SessionEnvironmentStoreTests",
            dependencies: ["StarHubCore"],
            path: "Tests/SessionEnvironmentStoreTests"
        ),
        .testTarget(
            name: "BisectionCopyTests",
            path: "Tests/BisectionCopyTests"
        ),
        .testTarget(
            name: "LzxdBitstreamTests",
            dependencies: ["StarHubCore"],
            path: "Tests/LzxdBitstreamTests"
        ),
        .testTarget(
            name: "LzxdWindowTests",
            dependencies: ["StarHubCore"],
            path: "Tests/LzxdWindowTests"
        ),
        .testTarget(
            name: "LzxdTreeTests",
            dependencies: ["StarHubCore"],
            path: "Tests/LzxdTreeTests"
        ),
        .testTarget(
            name: "LzxdDecoderTests",
            dependencies: ["StarHubCore"],
            path: "Tests/LzxdDecoderTests"
        ),
        .testTarget(
            name: "XnbStringDictionaryReaderTests",
            dependencies: ["StarHubCore"],
            path: "Tests/XnbStringDictionaryReaderTests"
        ),
        .testTarget(
            name: "XnbOracleTests",
            dependencies: ["StarHubCore"],
            path: "Tests/XnbOracleTests"
        ),
        .testTarget(
            name: "GlossaryBuilderTests",
            dependencies: ["StarHubCore"],
            path: "Tests/GlossaryBuilderTests"
        ),
        .testTarget(
            name: "OllamaCapabilitiesTests",
            dependencies: ["StarHubCore"],
            path: "Tests/OllamaCapabilitiesTests"
        ),
        .testTarget(
            name: "LocalModelAdvisorTests",
            dependencies: ["StarHubCore"],
            path: "Tests/LocalModelAdvisorTests"
        ),
        .testTarget(
            name: "GlossaryMatchingTests",
            dependencies: ["StarHubCore"],
            path: "Tests/GlossaryMatchingTests"
        ),
        .testTarget(
            name: "GlossaryStoreTests",
            dependencies: ["StarHubCore"],
            path: "Tests/GlossaryStoreTests"
        ),
        .testTarget(
            name: "TranslationBaselineTests",
            dependencies: ["StarHubCore"],
            path: "Tests/TranslationBaselineTests"
        ),
        .testTarget(
            name: "TranslationBatchPlannerTests",
            dependencies: ["StarHubCore"],
            path: "Tests/TranslationBatchPlannerTests"
        ),
        .testTarget(
            name: "LocalLLMEndpointTests",
            dependencies: ["StarHubCore"],
            path: "Tests/LocalLLMEndpointTests"
        ),
        .testTarget(
            name: "LocalLLMClientTests",
            dependencies: ["StarHubCore"],
            path: "Tests/LocalLLMClientTests"
        ),
        .testTarget(
            name: "TranslationLotTests",
            dependencies: ["StarHubCore"],
            path: "Tests/TranslationLotTests"
        ),
        .testTarget(
            name: "TranslationLotMergeTests",
            dependencies: ["StarHubCore"],
            path: "Tests/TranslationLotMergeTests"
        ),
        .testTarget(
            name: "TranslationLotArchiveTests",
            dependencies: ["StarHubCore"],
            path: "Tests/TranslationLotArchiveTests"
        ),
        .testTarget(
            name: "BackupBrowserTests",
            dependencies: ["StarHubCore"],
            path: "Tests/BackupBrowserTests"
        ),
        .testTarget(
            name: "ProfileFactoryTests",
            dependencies: ["StarHubCore"],
            path: "Tests/ProfileFactoryTests"
        ),
        .testTarget(
            name: "ArchiveListingTests",
            dependencies: ["StarHubCore"],
            path: "Tests/ArchiveListingTests"
        ),
        .testTarget(
            name: "DownloadProgressTests",
            dependencies: ["StarHubCore"],
            path: "Tests/DownloadProgressTests"
        ),
        .testTarget(
            name: "TranslationCoverageCacheTests",
            dependencies: ["StarHubCore"],
            path: "Tests/TranslationCoverageCacheTests"
        ),
        .testTarget(
            name: "ProfileTranslationCoverageTests",
            dependencies: ["StarHubCore"],
            path: "Tests/ProfileTranslationCoverageTests"
        ),
        .testTarget(
            name: "TranslationWorklistTests",
            dependencies: ["StarHubCore"],
            path: "Tests/TranslationWorklistTests"
        ),
        .testTarget(
            name: "ConfigBackupBrowserTests",
            dependencies: ["StarHubCore"],
            path: "Tests/ConfigBackupBrowserTests"
        ),
        .testTarget(
            name: "ProfileDiagnosticsTests",
            dependencies: ["StarHubCore"],
            path: "Tests/ProfileDiagnosticsTests"
        ),
        .testTarget(
            name: "ProfileApplyPlanTests",
            dependencies: ["StarHubCore"],
            path: "Tests/ProfileApplyPlanTests"
        ),
        .testTarget(
            name: "SmapiVersionEvidenceTests",
            dependencies: ["StarHubCore"],
            path: "Tests/SmapiVersionEvidenceTests"
        ),
        .testTarget(
            name: "RequestEpochTests",
            dependencies: ["StarHubCore"],
            path: "Tests/RequestEpochTests"
        ),
        .testTarget(
            name: "ModPlatformWarningsTests",
            dependencies: ["StarHubCore"],
            path: "Tests/ModPlatformWarningsTests"
        ),
        .testTarget(
            name: "ModFolderRenameTests",
            dependencies: ["StarHubCore"],
            path: "Tests/ModFolderRenameTests"
        ),
        .testTarget(
            name: "ModFolderBulkMoveTests",
            dependencies: ["StarHubCore"],
            path: "Tests/ModFolderBulkMoveTests"
        ),
        .testTarget(
            name: "ModTrashTests",
            dependencies: ["StarHubCore"],
            path: "Tests/ModTrashTests"
        ),
        .testTarget(
            name: "SettingsSectionOrderTests",
            dependencies: ["StarHubCore"],
            path: "Tests/SettingsSectionOrderTests"
        ),
        .testTarget(
            name: "NexusArchiveStoreTests",
            dependencies: ["StarHubCore"],
            path: "Tests/NexusArchiveStoreTests"
        ),
        .testTarget(
            name: "ConfigLabelResolverTests",
            dependencies: ["StarHubCore"],
            path: "Tests/ConfigLabelResolverTests"
        ),
        .testTarget(
            name: "FileRecoveryTests",
            dependencies: ["StarHubCore"],
            path: "Tests/FileRecoveryTests"
        ),
        .testTarget(
            name: "TranslationRecoveryTests",
            dependencies: ["StarHubCore"],
            path: "Tests/TranslationRecoveryTests"
        ),
        .testTarget(
            name: "FolderDigestTests",
            dependencies: ["StarHubCore"],
            path: "Tests/FolderDigestTests"
        ),
        .testTarget(
            name: "DeepLLiveTests",
            dependencies: ["StarHubCore"],
            path: "Tests/DeepLLiveTests"
        ),
        .testTarget(
            name: "TranslationFragmentTests",
            dependencies: ["StarHubCore"],
            path: "Tests/TranslationFragmentTests"
        ),
        .testTarget(
            name: "DeepLDesktopTests",
            dependencies: ["StarHubCore"],
            path: "Tests/DeepLDesktopTests"
        ),
        .testTarget(
            name: "KeychainSecretTests",
            dependencies: ["StarHubCore"],
            path: "Tests/KeychainSecretTests"
        ),
        .testTarget(
            name: "TranslationEngineTests",
            dependencies: ["StarHubCore"],
            path: "Tests/TranslationEngineTests"
        ),
        .testTarget(
            name: "DeepLClientTests",
            dependencies: ["StarHubCore"],
            path: "Tests/DeepLClientTests"
        ),
        .testTarget(
            name: "TokenShieldTests",
            dependencies: ["StarHubCore"],
            path: "Tests/TokenShieldTests"
        ),
        .testTarget(
            name: "ProfileConfigStoreTests",
            dependencies: ["StarHubCore"],
            path: "Tests/ProfileConfigStoreTests"
        ),
        .testTarget(
            name: "HomeAttentionTests",
            dependencies: ["StarHubCore"],
            path: "Tests/HomeAttentionTests"
        ),
        .testTarget(
            name: "SaveFarmerPaletteTests",
            dependencies: ["StarHubCore"],
            path: "Tests/SaveFarmerPaletteTests"
        ),
        .testTarget(
            name: "SaveFarmNameResolverTests",
            dependencies: ["StarHubCore"],
            path: "Tests/SaveFarmNameResolverTests"
        ),
        .testTarget(
            name: "HealthIssueTests",
            dependencies: ["StarHubCore"],
            path: "Tests/HealthIssueTests"
        ),
        .testTarget(
            name: "BugReportLinkTests",
            dependencies: ["StarHubCore"],
            path: "Tests/BugReportLinkTests"
        ),
        .testTarget(
            name: "ConfigSecretFieldTests",
            dependencies: ["StarHubCore"],
            path: "Tests/ConfigSecretFieldTests"
        ),
        .testTarget(
            name: "ConfigRestoreWhileRunningTests",
            dependencies: ["StarHubCore"],
            path: "Tests/ConfigRestoreWhileRunningTests"
        ),
        .testTarget(
            name: "ConfigBackupSoleCopyTests",
            dependencies: ["StarHubCore"],
            path: "Tests/ConfigBackupSoleCopyTests"
        ),
        .testTarget(
            name: "BackupRetentionSummaryTests",
            dependencies: ["StarHubCore"],
            path: "Tests/BackupRetentionSummaryTests"
        ),
        .testTarget(
            name: "SidebarOrderTests",
            dependencies: ["StarHubCore"],
            path: "Tests/SidebarOrderTests"
        ),
        .testTarget(
            name: "CommandPaletteSearchTests",
            dependencies: ["StarHubCore"],
            path: "Tests/CommandPaletteSearchTests"
        ),
        .testTarget(
            name: "FolderRescanPolicyTests",
            dependencies: ["StarHubCore"],
            path: "Tests/FolderRescanPolicyTests"
        ),
        .testTarget(
            name: "AppSupportMigrationTests",
            dependencies: ["StarHubCore"],
            path: "Tests/AppSupportMigrationTests"
        ),
        .testTarget(
            name: "DefaultsMigrationTests",
            dependencies: ["StarHubCore"],
            path: "Tests/DefaultsMigrationTests"
        ),
        .testTarget(
            name: "SteamLoginUsersTests",
            dependencies: ["StarHubCore"],
            path: "Tests/SteamLoginUsersTests"
        ),
        .testTarget(
            name: "GameDirLocatorTests",
            dependencies: ["StarHubCore"],
            path: "Tests/GameDirLocatorTests"
        ),
        .testTarget(
            name: "GameEnvironmentStoreTests",
            dependencies: ["StarHubCore"],
            path: "Tests/GameEnvironmentStoreTests"
        ),
        .testTarget(
            name: "GuidedPilotTests",
            dependencies: ["StarHubCore"],
            path: "Tests/GuidedPilotTests"
        ),
    ],
    // ⚠️ Le bump en tools-version 6.0 bascule **toutes** les cibles en mode
    // Swift 6 par défaut : les ~30 cibles de test comprises. Ce plancher
    // explicite les garde en v5 ; seule `StarHubCore` monte, par son
    // `swiftSettings` (P5-L5).
    swiftLanguageModes: [.v5]
)
