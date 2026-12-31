import SwiftUI

private struct RenameFolderSheet: Identifiable {
    let name: String
    var id: String { name }
}

/// Unified Overview & Alerts tab inside `DiagnosticsView`.
/// Uses native macOS `Form().formStyle(.grouped)` + `LabeledContent` so status,
/// alerts, and SMAPI health diagnostics share one consistent System Settings design.
struct DiagnosticsHealthView: View {
    var viewModel: StarHubTHViewModel
    @ObservedObject var localization: LocalizationStore
    @Binding var currentTab: SidebarDestination
    var searchText: String = ""
    var onClearSearch: () -> Void = {}

    @ObservedObject private var bisection: BisectionRunner
    @State private var renameSheet: RenameFolderSheet?
    @State private var scrollRequest: ScrollRequest?

    init(viewModel: StarHubTHViewModel,
         localization: LocalizationStore,
         currentTab: Binding<SidebarDestination>,
         searchText: String = "",
         onClearSearch: @escaping () -> Void = {}) {
        self.viewModel = viewModel
        self.localization = localization
        self._currentTab = currentTab
        self.searchText = searchText
        self.onClearSearch = onClearSearch
        self.bisection = viewModel.bisection
    }

    private struct ScrollRequest: Equatable {
        let anchor: String
        let id = UUID()
    }

    private var diagnostics: SmapiDiagnostics? {
        guard let diag = viewModel.smapiDiagnostics, !diag.isEmpty else { return nil }
        return diag
    }

    private var trimmedSearch: String {
        searchText.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var filteredIssues: [HealthIssue] {
        let all = viewModel.healthIssues
        guard !trimmedSearch.isEmpty else { return all }
        return all.filter { issue in
            let title = issue.titleKey.map { localization.L($0) } ?? issue.title
            return title.localizedCaseInsensitiveContains(trimmedSearch)
                || (issue.detail?.localizedCaseInsensitiveContains(trimmedSearch) ?? false)
        }
    }

    private var hasActiveBisection: Bool {
        bisection.state != nil || bisection.interruptedSnapshot != nil
    }

    var body: some View {
        let issues = filteredIssues
        ScrollViewReader { proxy in
            Form {
                if hasActiveBisection {
                    BisectionCard(vm: viewModel, localization: localization)
                        .id("bisection")
                }

                if let diag = diagnostics {
                    statusSection(diag)
                }

                if !trimmedSearch.isEmpty && issues.isEmpty {
                    Section {
                        ContentUnavailableView {
                            Label(localization.L(L10n.Discovery.noMatch), systemImage: "magnifyingglass")
                        } actions: {
                            Button(localization.L(L10n.Discovery.clearSearch), action: onClearSearch)
                                .buttonStyle(.bordered)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, AppDesign.Spacing.md)
                    }
                } else {
                    alertSection(.critical, in: issues)
                    alertSection(.warning, in: issues)
                    alertSection(.info, in: issues)
                }

                if let diag = diagnostics {
                    SmapiHealthCard(vm: viewModel, localization: localization,
                                    showBlock: requestScroll,
                                    showBisection: { viewModel.navigationStore.showsBisectionSheet = true })
                } else if viewModel.healthIssues.isEmpty {
                    Section {
                        ContentUnavailableView {
                            Label(localization.L(L10n.Logs.segmentHealth), systemImage: "stethoscope")
                        } description: {
                            Text(localization.L(L10n.Logs.healthEmpty))
                        } actions: {
                            Button {
                                viewModel.refreshSmapiLog()
                            } label: {
                                Label(localization.L(L10n.Updates.recheckLog), systemImage: "arrow.clockwise")
                            }
                            .buttonStyle(.borderedProminent)
                        }
                        .padding(.vertical, AppDesign.Spacing.md)
                        .frame(maxWidth: .infinity)
                    }
                }
            }
            .formStyle(.grouped)
            .scrollContentBackground(.hidden)
            .background(AppDesign.Color.windowBg)
            .task(id: scrollRequest?.id) {
                guard let request = scrollRequest else { return }
                await Task.yield()
                withAnimation { proxy.scrollTo(request.anchor, anchor: .top) }
            }
        }
        .sheet(item: $renameSheet) { target in
            renameSheetContent(target.name)
        }
    }

    private func requestScroll(_ anchor: String) {
        scrollRequest = ScrollRequest(anchor: anchor)
    }

    // MARK: - Top Status Section

    @ViewBuilder
    private func statusSection(_ diag: SmapiDiagnostics) -> some View {
        let actionable = viewModel.healthIssues.actionableCount
        let isHealthy = diag.problemCount == 0 && actionable == 0

        Section {
            HStack(alignment: .center, spacing: AppDesign.Spacing.md) {
                Image(systemName: isHealthy ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                    .font(.system(size: 24))
                    .foregroundStyle(isHealthy ? AppDesign.Color.success : AppDesign.Color.warning)
                    .frame(width: 28, alignment: .center)

                VStack(alignment: .leading, spacing: 2) {
                    Text(isHealthy
                         ? localization.L(L10n.Logs.healthHealthy)
                         : localization.plural(L10n.Health.openAlerts, max(actionable, diag.problemCount)))
                        .font(AppDesign.Font.headline(.semibold))
                    let summaryLine = versionLine(for: diag)
                    if !summaryLine.isEmpty {
                        Text(summaryLine)
                            .font(AppDesign.Font.footnote)
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }

                Spacer(minLength: AppDesign.Spacing.sm)

                if viewModel.smapiLogStale {
                    staleBadge
                }
            }
            .padding(.vertical, 2)
        }
    }

    // MARK: - Native Grouped Alerts Sections

    @ViewBuilder
    private func alertSection(_ severity: HealthIssue.Severity, in issues: [HealthIssue]) -> some View {
        let bucket = issues.filter { $0.severity == severity }
        if !bucket.isEmpty {
            Section("\(localization.L(severity.l10nKey)) (\(bucket.count))") {
                ForEach(bucket) { issue in
                    alertRow(for: issue)
                        .contextMenu {
                            ForEach(issue.actions) { action in
                                Button(actionLabel(for: action)) { perform(action) }
                            }
                        }
                }
            }
        }
    }

    private func alertRow(for issue: HealthIssue) -> some View {
        let mods = issue.actions.filter { if case .openMod = $0 { true } else { false } }
        let trailingActions = mods.count > 1 ? issue.actions.filter { !mods.contains($0) } : issue.actions

        return LabeledContent {
            HStack(spacing: AppDesign.Spacing.xs) {
                if mods.count > 1 {
                    ModPairDetailMenu(
                        folders: mods.compactMap { if case .openMod(let f) = $0 { f } else { nil } },
                        name: { ModFocusResolver.resolve($0, in: viewModel.scanStore.mods)?.name ?? $0 },
                        navigation: viewModel.navigationStore,
                        localization: localization
                    )
                }
                ForEach(trailingActions) { action in
                    actionButtons(for: action)
                }
            }
        } label: {
            HStack(alignment: .top, spacing: AppDesign.Spacing.sm) {
                Image(systemName: symbol(for: issue.severity))
                    .foregroundStyle(tint(for: issue.severity))
                    .frame(width: 18, alignment: .center)
                    .padding(.top, 1)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text(issue.titleKey.map { localization.L($0) } ?? issue.title)
                        .font(AppDesign.Font.body)
                    if let detail = issue.detail {
                        Text(detail)
                            .font(AppDesign.Font.footnote)
                            .foregroundStyle(.secondary)
                            .lineLimit(2)
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func actionButtons(for action: HealthIssue.Action) -> some View {
        let premiumNexusId: Int? = if case .reinstallFromNexus(let id) = action, viewModel.nexusDirectDownloadUnavailable { id } else { nil }
        Group {
            Button(actionLabel(for: action)) { perform(action) }
                .disabled(premiumNexusId != nil)
                .help(premiumNexusId != nil ? localization.L(L10n.Mods.premiumOnlyHint) : "")
            if let premiumNexusId {
                Button {
                    NSWorkspace.shared.open(MissingDependencies.filesPage(nexusId: premiumNexusId))
                } label: {
                    Label(localization.L(L10n.Mods.translationOpenNexus), systemImage: "arrow.up.right.square")
                }
            }
        }
        .lineLimit(1)
        .fixedSize()
        .buttonStyle(.bordered)
        .controlSize(.small)
    }

    private func actionLabel(for action: HealthIssue.Action) -> String {
        switch action {
        case .openMod, .openModDependencies: return localization.L(L10n.Health.actionOpenMod)
        case .openModConfig: return localization.L(L10n.Health.actionOpenSetting)
        case .openLogs: return localization.L(L10n.Health.actionOpenLogs)
        case .revealInFinder: return localization.L(L10n.Health.actionRevealInFinder)
        case .renameFolder: return localization.L(L10n.Health.actionRenameFolder)
        case .repairManifest: return localization.L(L10n.Health.actionRepairManifest)
        case .reinstallFromNexus: return localization.L(L10n.Health.actionReinstallNexus)
        case .setAsideStaleBinaries: return localization.L(L10n.Health.actionSetAsideBinaries)
        }
    }

    private func perform(_ action: HealthIssue.Action) {
        switch action {
        case .openMod(let query):
            viewModel.navigationStore.openModDetail(folderName: query, door: .alert(dependency: false))
        case .openModDependencies(let query):
            viewModel.navigationStore.openModDetail(folderName: query, door: .alert(dependency: true))
        case .openModConfig(let folderName, let keyPath):
            if viewModel.openModConfig(forFolder: folderName, keyPath: keyPath) { currentTab = .mods }
        case .openLogs(let searchText):
            viewModel.navigationStore.openLog(search: searchText)
        case .revealInFinder(let paths):
            NSWorkspace.shared.activateFileViewerSelecting(paths.map { URL(fileURLWithPath: $0) })
        case .renameFolder(let name):
            renameSheet = RenameFolderSheet(name: name)
        case .repairManifest(let folderName):
            viewModel.restoreManifest(folderName: folderName)
        case .reinstallFromNexus(let nexusId):
            viewModel.downloadModFromNexus(nexusId: nexusId)
        case .setAsideStaleBinaries(let saves):
            guard !viewModel.isGameRunning() else {
                viewModel.showModal(message: localization.L(L10n.Health.pureBinaryGameRunning))
                return
            }
            PureBinarySave.setAsideStale(saves)
            viewModel.reloadSaves()
        }
    }

    private func renameSheetContent(_ name: String) -> some View {
        VStack(spacing: 0) {
            ScrollView {
                ModFolderRenameSection(vm: viewModel, localization: localization, folderName: name) {
                    renameSheet = nil
                }
                .padding(AppDesign.Spacing.lg)
            }
            Divider()
            HStack {
                Spacer()
                Button(localization.L(L10n.Main.ok)) { renameSheet = nil }
                    .keyboardShortcut(.defaultAction)
            }
            .padding(AppDesign.Spacing.md)
        }
        .frame(minWidth: 560, idealWidth: 680, minHeight: 360, idealHeight: 480)
    }

    // MARK: - Helpers

    private func symbol(for severity: HealthIssue.Severity) -> String {
        switch severity {
        case .critical: return AppDesign.Status.error.symbol
        case .warning: return AppDesign.Status.warning.symbol
        case .info: return AppDesign.Status.info.symbol
        }
    }

    private func tint(for severity: HealthIssue.Severity) -> Color {
        switch severity {
        case .critical: return AppDesign.Color.error
        case .warning: return AppDesign.Color.warning
        case .info: return AppDesign.Color.info
        }
    }

    private var staleBadge: some View {
        HStack(spacing: AppDesignCore.Spacing.xs) {
            Image(systemName: "clock.badge.exclamationmark")
                .font(AppDesign.Font.iconXS)
            Text(localization.L(L10n.Logs.healthStale))
                .font(AppDesign.Font.iconXS(.medium))
            if let age = SmapiLogSource(logDate: viewModel.smapiLogDate, isStale: true,
                                        locale: Locale.autoupdatingCurrent)?.staleAge {
                Text(age).font(AppDesign.Font.iconXS)
            }
        }
        .padding(.horizontal, AppDesignCore.Spacing.sm)
        .padding(.vertical, 3)
        .background(AppDesign.Color.warning.opacity(AppDesignCore.Opacity.medium),
                    in: RoundedRectangle(cornerRadius: AppDesignCore.Radius.sm))
        .foregroundStyle(AppDesign.Color.warning)
    }

    private func versionLine(for d: SmapiDiagnostics) -> String {
        var parts: [String] = []
        if let v = d.smapiVersion { parts.append("SMAPI \(v)") }
        if let g = d.gameVersion { parts.append("Stardew Valley \(g)") }
        if let m = d.modsLoaded { parts.append(String(format: localization.L(L10n.Logs.healthModsCount), Int64(m))) }
        if let c = d.contentPacksLoaded { parts.append(String(format: localization.L(L10n.Logs.healthPacksCount), Int64(c))) }
        return parts.joined(separator: "  ·  ")
    }
}
