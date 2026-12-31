import SwiftUI

/// Mod Backups & Storage hub: Install Backups, Config Backups, Recoverable Files,
/// and Storage/Cleanup — using native macOS HIG toolbar principal segmented control
/// and unified toolbar search (`⌘F`).
struct BackupsView: View {
    var vm: StarHubTHViewModel
    @ObservedObject var localization: LocalizationStore
    /// Filter passed from the config editor ("All backups of this mod…").
    @State private var configFilter: String?
    @State private var searchText = ""
    @State private var searchPresented = false

    var body: some View {
        Group {
            switch navigation.backupsSegment {
            case .install:
                ModInstallBackupsView(vm: vm, localization: localization, search: $searchText)
            case .config:
                ModConfigBackupsView(vm: vm, localization: localization,
                                     modFilter: $configFilter, search: $searchText)
            case .files:
                RecoverableFilesView(viewModel: vm, localization: localization, search: $searchText)
            case .storage:
                MaintenanceView(vm: vm, localization: localization, embedded: true)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(AppDesign.Color.windowBg)
        .navigationSubtitle(subtitleText)
        .searchable(text: $searchText, isPresented: $searchPresented,
                    placement: .toolbar, prompt: localization.L(L10n.ModInstall.backupsSearch))
        .background {
            if navigation.backupsSegment != .storage {
                Button(localization.L(L10n.ModInstall.backupsSearch)) { searchPresented = true }
                    .keyboardShortcut("f", modifiers: .command)
                    .opacity(0)
                    .accessibilityHidden(true)
            }
        }
        .toolbar {
            ToolbarItem(placement: .principal) {
                Picker(localization.L(L10n.A11y.backupsSegment), selection: Binding(
                    get: { navigation.backupsSegment },
                    set: { navigation.backupsSegment = $0 }
                )) {
                    ForEach(BackupsSegment.allCases, id: \.self) { segment in
                        Text(label(segment)).tag(segment)
                    }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .fixedSize()
            }

            if navigation.backupsSegment == .storage {
                ToolbarItem(placement: .automatic) {
                    if vm.isBuildingMaintenanceReport {
                        ProgressView().controlSize(.small)
                    } else {
                        Button {
                            vm.buildMaintenanceReport()
                            vm.refreshTrash()
                            vm.refreshNexusArchives()
                        } label: {
                            Label(localization.L(L10n.ModInstall.refreshBackups), systemImage: "arrow.clockwise")
                        }
                        .help(localization.L(L10n.ModInstall.refreshBackups))
                    }
                }
            }

            if #available(macOS 26.0, *), navigation.backupsSegment != .storage {
                DefaultToolbarItem(kind: .search, placement: .automatic)
            }
        }
        .onAppear(perform: consumeConfigFocus)
        .onChange(of: navigation.pendingConfigBackupsFocus) { _, _ in consumeConfigFocus() }
    }

    private var navigation: NavigationStore { vm.navigationStore }

    private var subtitleText: String {
        if navigation.backupsSegment == .storage, let report = vm.maintenanceReport {
            return String(format: localization.L(L10n.Maintenance.headerTotal),
                          SharedFormatters.bytes(report.totalBytes))
        }
        return localization.L(L10n.Backups.pageSubtitle)
    }

    private func consumeConfigFocus() {
        guard let folder = navigation.pendingConfigBackupsFocus else { return }
        configFilter = folder
        navigation.pendingConfigBackupsFocus = nil
    }

    private func label(_ segment: BackupsSegment) -> String {
        switch segment {
        case .install: return localization.L(L10n.Backups.segmentInstall)
        case .config:  return localization.L(L10n.Backups.segmentConfig)
        case .files:   return localization.L(L10n.Backups.segmentFiles)
        case .storage: return localization.L(L10n.Maintenance.title)
        }
    }
}
