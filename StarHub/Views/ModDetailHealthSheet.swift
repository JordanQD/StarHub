import SwiftUI

/// Native macOS grouped `Form` sheet consolidating a mod's health checks,
/// dependencies, error history, and conflicts — zero nested cards or custom shells.
struct ModDetailHealthSheet: View {
    var vm: StarHubViewModel
    @ObservedObject var localization: LocalizationStore
    let mod: ModItem
    let live: ModItem
    @ObservedObject var keybindScanService: KeybindScanService
    @AppStorage(UDKey.dismissedPerformanceOverlaps) private var dismissedOverlapsRaw = ""
    @Environment(\.dismiss) private var dismiss

    private var healthEntries: [ModHealthChecklist.Entry] {
        var inputs = ModHealthChecklist.Inputs()
        inputs.isMalicious = MaliciousModBanner.hit(for: live, in: vm) != nil
        inputs.anomaly = vm.anomaly(for: live)
        inputs.compatibilityWarning = vm.compatibilityWarning(for: live)?.verdict.status
        inputs.knownToCompatibilityList = live.components.contains { vm.modCompatibility[$0.uniqueId] != nil }
        inputs.declaredConflicts = vm.modConflictVerdicts
            .reportedPairs(involving: mod.folderName, installed: vm.scanStore.mods).count
        inputs.keybindConflicts = keybindScanService.report.map { report in
            let c = report.conflicts(affecting: mod.folderName)
            return c.collisions.count + c.gameConflicts.count
        }
        inputs.performanceOverlaps = PerformanceOverlapDetailRows
            .matches(for: live, in: vm.scanStore.mods.flattenedMods, dismissedRaw: dismissedOverlapsRaw).count
        inputs.nexusPage = vm.nexusPageState(for: live)?.state
        inputs.hasNexusPage = (Int(vm.resolvedNexusModId(for: mod)) ?? 0) > 0
        return ModHealthChecklist.entries(inputs)
    }

    var body: some View {
        let entries = healthEntries

        VStack(spacing: 0) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(localization.L(L10n.Mods.tabHealth))
                        .font(.headline)
                        .accessibilityAddTraits(.isHeader)
                    Text(mod.name)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                Spacer()
            }
            .padding(.horizontal, AppDesign.Spacing.xl)
            .padding(.vertical, AppDesign.Spacing.md)
            .background(.bar)
            Divider()

            Form {
                Section {
                    ForEach(entries, id: \.check) { entry in
                        LabeledContent {
                            Text(stateText(entry))
                                .font(.callout)
                                .foregroundStyle(entry.status.needsAttention
                                                 ? ModHealthSummary.tint(entry.status)
                                                 : .secondary)
                                .monospacedDigit()
                        } label: {
                            Label {
                                Text(localization.L(ModHealthSummary.label(entry.check)))
                            } icon: {
                                Image(systemName: ModHealthSummary.icon(entry.status))
                                    .foregroundStyle(ModHealthSummary.tint(entry.status))
                            }
                        }
                    }
                }

                if MaliciousModBanner.hit(for: live, in: vm) != nil
                    || vm.anomaly(for: live) != nil
                    || vm.compatibilityWarning(for: live) != nil
                    || vm.nexusPageState(for: live) != nil {
                    Section {
                        MaliciousModBanner(vm: vm, localization: localization, mod: live)
                        if let anomaly = vm.anomaly(for: live) {
                            ModAnomalyCard(anomaly: anomaly, vm: vm, localization: localization,
                                           currentFolder: live.folderName) { }
                        }
                        CompatibilityBanner(vm: vm, localization: localization, mod: live)
                        NexusPageBanner(vm: vm, localization: localization, mod: live)
                    }
                }

                Section(DependencyTreeView.tabTitle(viewModel: vm, mod: mod, localization: localization)) {
                    if mod.dependencies.isEmpty && (mod.children?.allSatisfy(\.dependencies.isEmpty) ?? true) {
                        Text(localization.L(L10n.VM.noDependenciesFound))
                            .foregroundStyle(.secondary)
                    } else {
                        DependencyTreeView(vm: vm, localization: localization, mod: mod)
                    }
                }

                errorHistorySection
                declaredConflictsSection
                keybindConflictsSection
            }
            .formStyle(.grouped)
            .scrollContentBackground(.hidden)

            Divider()
            HStack {
                Spacer()
                Button(localization.L(L10n.Main.close)) {
                    dismiss()
                }
                .keyboardShortcut(.cancelAction)
            }
            .padding(.horizontal, AppDesign.Spacing.xl)
            .padding(.vertical, AppDesign.Spacing.md)
            .background(.bar)
        }
        .frame(minWidth: 520, idealWidth: 580, minHeight: 460, idealHeight: 580)
    }

    private func stateText(_ entry: ModHealthChecklist.Entry) -> String {
        if let count = entry.count { return "\(count)" }
        switch entry.status {
        case .ok:            return localization.L(L10n.ModHealth.stateOk)
        case .unmeasured:    return localization.L(L10n.ModHealth.stateUnmeasured)
        case .notApplicable: return localization.L(L10n.ModHealth.stateNa)
        case .info, .warning, .error:
            if entry.check == .compatibility,
               let status = vm.compatibilityWarning(for: live)?.verdict.status {
                return CompatibilityWarning.label(status, localization)
            }
            return localization.L(L10n.ModHealth.stateAttention)
        }
    }

    // MARK: - Error History

    @ViewBuilder
    private var errorHistorySection: some View {
        let records = vm.modErrorHistory.history(for: mod.folderName)
        if !records.isEmpty {
            Section {
                ForEach(records, id: \.version) { record in
                    VStack(alignment: .leading, spacing: 4) {
                        HStack(spacing: 6) {
                            Text(record.version)
                                .font(.system(size: 12, weight: .medium, design: .monospaced))
                            if record.version == mod.version {
                                Text(localization.L(L10n.Mods.errorHistoryCurrent))
                                    .font(AppDesign.Font.iconXXS(.medium))
                                    .padding(.horizontal, 5)
                                    .padding(.vertical, 1)
                                    .background(Color.accentColor.opacity(0.15))
                                    .foregroundStyle(Color.accentColor)
                                    .clipShape(RoundedRectangle(cornerRadius: 3))
                            }
                            Spacer()
                            if record.errorCount > 0 {
                                Label("\(record.errorCount)", systemImage: AppDesign.Status.error.symbol)
                                    .font(.caption)
                                    .foregroundStyle(AppDesign.Color.error)
                            }
                            if record.warningCount > 0 {
                                Label("\(record.warningCount)", systemImage: AppDesign.Status.warning.symbol)
                                    .font(.caption)
                                    .foregroundStyle(AppDesign.Color.warning)
                            }
                        }
                        Text(record.lastSeen, style: .date)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        ForEach(record.samples, id: \.self) { sample in
                            Text(sample)
                                .font(AppDesign.Font.monoIconXS)
                                .foregroundStyle(.secondary)
                                .lineLimit(2)
                                .textSelection(.enabled)
                        }
                    }
                    .padding(.vertical, 2)
                }
            } header: {
                Text(localization.L(L10n.Mods.errorHistory))
            }
        }
    }

    // MARK: - Declared Conflicts

    @ViewBuilder
    private var declaredConflictsSection: some View {
        let pairs = vm.modConflictVerdicts.reportedPairs(involving: mod.folderName, installed: vm.scanStore.mods)
        if !pairs.isEmpty {
            Section(localization.L(L10n.Conflicts.title)) {
                ForEach(pairs, id: \.self) { pair in
                    let otherFolder = pair.first == mod.folderName ? pair.second : pair.first
                    let otherName = vm.scanStore.mods.flattenedMods
                        .first(where: { $0.folderName == otherFolder })?.name ?? otherFolder
                    LabeledContent(otherName) {
                        Button(localization.L(L10n.Conflicts.dismissButton)) {
                            vm.dismissConflict(pair)
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                    }
                }
            }
        }
    }

    // MARK: - Keybind Conflicts

    @ViewBuilder
    private var keybindConflictsSection: some View {
        if let conflicts = keybindScanService.report?.conflicts(affecting: mod.folderName),
           !conflicts.isEmpty {
            Section(localization.L(L10n.Keybinds.title)) {
                ForEach(conflicts.collisions, id: \.combo) { collision in
                    VStack(alignment: .leading, spacing: 2) {
                        Text(collision.combo.display)
                            .font(.body.weight(.medium))
                        ForEach(KeybindScanner.groupedUses(collision.uses)) { use in
                            let paths = use.keyPaths.map { $0.joined(separator: ".") }.joined(separator: ", ")
                            Text("· \(use.modName) (\(paths))")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                                .truncationMode(.middle)
                        }
                    }
                    .padding(.vertical, 2)
                }

                ForEach(conflicts.gameConflicts, id: \.control.name) { conflict in
                    LabeledContent(conflict.control.name) {
                        Text(conflict.control.buttons.joined(separator: " / "))
                            .font(.caption.weight(.medium))
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
    }
}

/// Secondary full-page Translation workspace for an installed mod (pushed via
/// `navigationStore.editingModTranslation`, with native `<` back button).
struct ModTranslationPageView: View {
    var vm: StarHubViewModel
    @ObservedObject var localization: LocalizationStore
    let mod: ModItem

    @State private var backupTranslation: TranslationBackupFinder.Found?
    @State private var unloadableLocaleFiles: [I18nLocaleResolver.UnloadableLocaleFile] = []

    private var live: ModItem {
        vm.scanStore.mods.first { $0.folderName == mod.folderName } ?? mod
    }

    private var isTopLevel: Bool {
        vm.scanStore.mods.contains { $0.folderName == mod.folderName }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: AppDesign.Spacing.lg) {
                if isTopLevel {
                    TranslationSection(vm: vm, localization: localization, mod: live)
                }
                translationCoverageSummary
                TranslationDiffView(vm: vm, localization: localization, mod: mod)
            }
            .padding(AppDesign.Spacing.xl)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(AppDesign.Color.windowBg)
        .navigationSubtitle(localization.L(L10n.Mods.diffTab))
        .task {
            unloadableLocaleFiles = await vm.unloadableLocaleFiles(for: mod)
            guard !vm.activeTranslationLanguage.matchesModLanguages(mod.languages) else { return }
            backupTranslation = await vm.backupTranslation(for: mod)
        }
    }

    @ViewBuilder
    private var translationCoverageSummary: some View {
        if vm.activeTranslationLanguage.matchesModLanguages(mod.languages) || backupTranslation != nil
            || !unloadableLocaleFiles.isEmpty {
            VStack(alignment: .leading, spacing: AppDesign.Spacing.sm) {
                Text(localization.L(L10n.Mods.translationSection))
                    .font(AppDesign.Font.body(.semibold))

                ForEach(Array(unloadableLocaleFiles.enumerated()), id: \.offset) { _, file in
                    if let expected = file.expectedName {
                        TranslationNote(String(format: localization.L(L10n.Mods.translationUnloadableExpected),
                                               file.fileName, expected),
                                        icon: AppDesign.Status.warning.symbol, color: .secondary)
                    } else {
                        TranslationNote(String(format: localization.L(L10n.Mods.translationUnloadableUnknown),
                                               file.fileName),
                                        icon: AppDesign.Status.warning.symbol, color: .secondary)
                    }
                }

                if let backup = backupTranslation {
                    TranslationNote(String(format: localization.L(L10n.Mods.translationInBackup),
                                           backup.modifiedAt.formatted(date: .abbreviated, time: .omitted)),
                                    icon: "clock.arrow.circlepath", color: AppDesign.Color.warning,
                                    link: localization.L(L10n.Recovery.openFromDetail)) {
                        vm.navigationStore.editingModTranslation = nil
                        vm.navigationStore.openRecoverableFiles(for: mod.folderName)
                    }
                }

                if vm.outdatedKeyCount(for: mod) > 0 {
                    TranslationNote(String(format: localization.L(L10n.Mods.translationOutdatedKeys),
                                           vm.outdatedKeyCount(for: mod)),
                                    icon: "clock.badge.exclamationmark",
                                    color: DiffStateStyle.tint(.outdated))
                }

                if vm.activeTranslationLanguage.matchesModLanguages(mod.languages),
                   let coverage = vm.frenchCoverageDetail(for: mod) {
                    TranslationProgressBar(percent: coverage.displayPercent)
                    Text(String(format: localization.L(L10n.Mods.translationCounts),
                                coverage.translated, coverage.total))
                        .font(AppDesign.Font.footnote.monospacedDigit())
                        .foregroundStyle(.secondary)

                    if !coverage.empty.isEmpty {
                        TranslationNote(String(format: localization.L(L10n.Mods.translationEmpty),
                                               coverage.empty.count),
                                        icon: "exclamationmark.triangle.fill",
                                        color: AppDesign.Color.warning)
                    }
                    if !coverage.missing.isEmpty {
                        TranslationNote(String(format: localization.L(L10n.Mods.translationMissing),
                                               coverage.missing.count),
                                        icon: "text.badge.minus", color: .secondary)
                    }
                    if coverage.total > 0,
                       Double(coverage.identicalToSource.count) / Double(coverage.total) > 0.2 {
                        TranslationNote(String(format: localization.L(L10n.Mods.translationIdentical),
                                               coverage.identicalToSource.count),
                                        icon: "equal.circle", color: .secondary)
                    }
                    if !coverage.orphan.isEmpty {
                        TranslationNote(String(format: localization.L(L10n.Mods.translationOrphan),
                                               coverage.orphan.count),
                                        icon: "questionmark.circle", color: .secondary)
                    }
                } else if vm.activeTranslationLanguage.matchesModLanguages(mod.languages) {
                    Text(localization.L(L10n.Mods.translationPending))
                        .font(AppDesign.Font.footnote)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }
}
