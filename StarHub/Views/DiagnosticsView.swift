import SwiftUI

/// Streamlined Diagnostics hub with 3 flat native segments (no nested segmented controls):
/// Overview & Alerts · Mod Conflicts · Keybinds.
/// Raw SMAPI logs open directly in macOS Console.app; Bisection and Quarantine open on-demand as sheets.
struct DiagnosticsView: View {
    var viewModel: StarHubViewModel
    @ObservedObject var localization: LocalizationStore
    @Binding var currentTab: SidebarDestination

    @State private var searchText = ""
    @State private var searchPresented = false
    @State private var showsKeybindPlan = false
    @State private var quarantineSearchText = ""
    @State private var quarantineShowEmptyConfirm = false
    @State private var quarantineOpenFolderTrigger = 0

    private var navigation: NavigationStore { viewModel.navigationStore }

    private var segment: Binding<DiagnosticsSegment> {
        Binding(get: { navigation.diagnosticsSegment },
                set: { navigation.diagnosticsSegment = $0 })
    }

    private var activeSegment: DiagnosticsSegment {
        navigation.diagnosticsSegment
    }

    private var searchPrompt: String {
        switch activeSegment {
        case .keybinds:
            return localization.L(L10n.Keybinds.searchPlaceholder)
        case .health, .conflicts:
            return localization.L(L10n.Mods.searchMods)
        }
    }

    var body: some View {
        Group {
            switch activeSegment {
            case .health:
                DiagnosticsHealthView(viewModel: viewModel,
                                      localization: localization,
                                      currentTab: $currentTab,
                                      searchText: searchText,
                                      onClearSearch: clearSearch)
            case .conflicts:
                ModConflictsTabContent(vm: viewModel,
                                       localization: localization,
                                       searchQuery: searchText.trimmingCharacters(in: .whitespacesAndNewlines),
                                       onClearSearch: clearSearch)
            case .keybinds:
                KeybindReportSection(vm: viewModel,
                                     localization: localization,
                                     currentTab: $currentTab,
                                     showsPlan: $showsKeybindPlan,
                                     searchText: searchText,
                                     onClearSearch: clearSearch)
                    .safeAreaInset(edge: .bottom, spacing: 0) {
                        KeybindStatusBar(service: viewModel.keybindScanService, localization: localization)
                    }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(AppDesign.Color.windowBg)
        .navigationSubtitle(headerSummary)
        .searchable(text: $searchText,
                    isPresented: $searchPresented,
                    placement: .toolbar,
                    prompt: searchPrompt)
        .background {
            Button(searchPrompt) { searchPresented = true }
                .keyboardShortcut("f", modifiers: .command)
                .opacity(0)
                .accessibilityHidden(true)
        }
        .toolbar {
            ToolbarItem(placement: .principal) {
                Picker(localization.L(L10n.A11y.diagnosticsSegment), selection: segment) {
                    ForEach(DiagnosticsSegment.allCases, id: \.self) { value in
                        Text(label(value)).tag(value)
                    }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .fixedSize()
            }

            if #available(macOS 26.1, *) {
                if activeSegment == .keybinds {
                    ToolbarItemGroup {
                        KeybindToolbarActions(vm: viewModel,
                                              service: viewModel.keybindScanService,
                                              localization: localization,
                                              showsPlan: $showsKeybindPlan)
                    }
                } else {
                    ToolbarItem { refreshLogButton }
                        .visibilityPriority(.high)
                }

                ToolbarItem { openConsoleButton }
                    .visibilityPriority(.low)

                ToolbarItem { toolsMenu }
                    .visibilityPriority(.high)

                DefaultToolbarItem(kind: .search, placement: .automatic)
            } else {
                ToolbarItemGroup {
                    if activeSegment == .keybinds {
                        KeybindToolbarActions(vm: viewModel,
                                              service: viewModel.keybindScanService,
                                              localization: localization,
                                              showsPlan: $showsKeybindPlan)
                    } else {
                        refreshLogButton
                    }

                    openConsoleButton
                    toolsMenu
                }

                if #available(macOS 26.0, *) {
                    DefaultToolbarItem(kind: .search, placement: .automatic)
                }
            }
        }
        .onChange(of: navigation.diagnosticsSegment) { _, _ in
            searchText = ""
        }
        .sheet(isPresented: $showsKeybindPlan) {
            KeybindPlanSheet(viewModel: viewModel, localization: localization)
        }
        .sheet(isPresented: Bindable(navigation).showsBisectionSheet) {
            bisectionSheet
        }
        .sheet(isPresented: Bindable(navigation).showsQuarantineSheet) {
            quarantineSheet
        }
    }

    // MARK: - Toolbar Actions

    private var refreshLogButton: some View {
        Button {
            viewModel.refreshSmapiLog()
        } label: {
            if viewModel.isRefreshingSmapiLog {
                ProgressView().controlSize(.small)
            } else {
                Label(localization.L(L10n.Updates.recheckLog), systemImage: "arrow.clockwise")
            }
        }
        .disabled(viewModel.isRefreshingSmapiLog)
        .help(localization.L(L10n.Updates.recheckLog))
    }

    private var openConsoleButton: some View {
        Button {
            navigation.openLog(search: "")
        } label: {
            Label(localization.L(L10n.Health.actionOpenLogs), systemImage: "terminal")
        }
        .help(localization.L(L10n.Health.actionOpenLogs))
    }

    private var toolsMenu: some View {
        Menu {
            Button {
                navigation.showsBisectionSheet = true
            } label: {
                Label(localization.L(L10n.Bisect.title), systemImage: "magnifyingglass")
            }

            Button {
                navigation.showsQuarantineSheet = true
            } label: {
                Label(localization.L(L10n.Main.quarantine), systemImage: "tray")
            }

            Divider()

            Button {
                viewModel.revealSmapiLogInFinder()
            } label: {
                Label(localization.L(L10n.Logs.healthReveal), systemImage: "folder")
            }

            Divider()

            ModlistReportMenu(vm: viewModel, localization: localization)
        } label: {
            Label(localization.L(L10n.Logs.logsShort), systemImage: "ellipsis.circle")
        }
    }

    // MARK: - On-Demand Tool Sheets

    private var bisectionSheet: some View {
        VStack(spacing: 0) {
            HStack {
                Text(localization.L(L10n.Bisect.title))
                    .font(.headline)
                    .accessibilityAddTraits(.isHeader)
                Spacer()
            }
            .padding(.horizontal, AppDesign.Spacing.xl)
            .padding(.vertical, AppDesign.Spacing.md)
            .background(.bar)
            Divider()

            Form {
                BisectionCard(vm: viewModel, localization: localization)
            }
            .formStyle(.grouped)

            Divider()
            HStack {
                Spacer()
                Button(localization.L(L10n.Main.close)) {
                    navigation.showsBisectionSheet = false
                }
                .keyboardShortcut(.cancelAction)
            }
            .padding(.horizontal, AppDesign.Spacing.xl)
            .padding(.vertical, AppDesign.Spacing.md)
            .background(.bar)
        }
        .frame(minWidth: 520, idealWidth: 580, minHeight: 280, idealHeight: 380)
    }

    private var quarantineSheet: some View {
        let hasEntries = !viewModel.maintenanceStore.quarantineEntries.isEmpty
        return VStack(spacing: 0) {
            HStack(spacing: AppDesign.Spacing.sm) {
                Text(localization.L(L10n.Main.quarantine))
                    .font(.headline)
                    .accessibilityAddTraits(.isHeader)
                Spacer()
                if viewModel.scanStore.scanProgress != nil {
                    ProgressView().controlSize(.small)
                }
                Button {
                    viewModel.refresh()
                } label: {
                    Label(localization.L(L10n.Quarantine.rescan), systemImage: "arrow.clockwise")
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
                .disabled(viewModel.scanStore.scanProgress != nil)

                Button {
                    quarantineOpenFolderTrigger += 1
                } label: {
                    Label(localization.L(L10n.Quarantine.openFolder), systemImage: "folder")
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
                .disabled(!hasEntries)

                Button(role: .destructive) {
                    quarantineShowEmptyConfirm = true
                } label: {
                    Label(localization.L(L10n.Quarantine.emptyTrash), systemImage: "trash")
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
                .disabled(!hasEntries)
            }
            .padding(.horizontal, AppDesign.Spacing.xl)
            .padding(.vertical, AppDesign.Spacing.md)
            .background(.bar)
            Divider()

            QuarantineView(vm: viewModel,
                           localization: localization,
                           embedded: true,
                           searchText: $quarantineSearchText,
                           showEmptyConfirmation: $quarantineShowEmptyConfirm,
                           openFolderTrigger: quarantineOpenFolderTrigger)

            Divider()
            HStack {
                Spacer()
                Button(localization.L(L10n.Main.close)) {
                    navigation.showsQuarantineSheet = false
                }
                .keyboardShortcut(.cancelAction)
            }
            .padding(.horizontal, AppDesign.Spacing.xl)
            .padding(.vertical, AppDesign.Spacing.md)
            .background(.bar)
        }
        .frame(minWidth: 740, idealWidth: 820, minHeight: 420, idealHeight: 540)
    }

    // MARK: - Helpers

    private func clearSearch() {
        withMotion(.snappy) { searchText = "" }
    }

    private var headerSummary: String {
        let smapi = viewModel.smapiInstalledVersion.map { "SMAPI \($0)" }
            ?? localization.L(L10n.Logs.headerNoSmapi)
        guard let source = SmapiLogSource(logDate: viewModel.smapiLogDate, isStale: false,
                                          locale: Locale.autoupdatingCurrent) else {
            return "\(smapi) · \(localization.L(L10n.Logs.headerNoLog))"
        }
        return "\(smapi) · " + String(format: localization.L(L10n.Logs.headerLogDate), source.date)
    }

    private func label(_ value: DiagnosticsSegment) -> String {
        switch value {
        case .health:    return localization.L(L10n.Logs.segmentOverview)
        case .conflicts: return localization.L(L10n.Logs.segmentConflicts)
        case .keybinds:  return localization.L(L10n.Logs.segmentKeybinds)
        }
    }
}
