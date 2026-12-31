import SwiftUI

/// Mod Backups & Storage hub: Install Backups & Config Backups in a concise
/// 2-segment toolbar control, with Recoverable Files and Storage/Maintenance
/// available as on-demand toolbar sheets so the toolbar and search bar stay uncluttered.
struct BackupsView: View {
    var vm: StarHubViewModel
    @ObservedObject var localization: LocalizationStore
    /// Filter passed from the config editor ("All backups of this mod…").
    @State private var configFilter: String?
    @State private var searchText = ""
    @State private var searchPresented = false
    @State private var showsRecoverableSheet = false
    @State private var recoverableSearch = ""
    @State private var showsStorageSheet = false

    private static let primarySegments: [BackupsSegment] = [.install, .config]

    private var activePrimarySegment: BackupsSegment {
        navigation.backupsSegment == .config ? .config : .install
    }

    var body: some View {
        Group {
            switch activePrimarySegment {
            case .config:
                ModConfigBackupsView(vm: vm, localization: localization,
                                     modFilter: $configFilter, search: $searchText)
            default:
                ModInstallBackupsView(vm: vm, localization: localization, search: $searchText)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(AppDesign.Color.windowBg)
        .navigationSubtitle(localization.L(L10n.Backups.pageSubtitle))
        .searchable(text: $searchText, isPresented: $searchPresented,
                    placement: .toolbar, prompt: localization.L(L10n.ModInstall.backupsSearch))
        .background {
            Button(localization.L(L10n.ModInstall.backupsSearch)) { searchPresented = true }
                .keyboardShortcut("f", modifiers: .command)
                .opacity(0)
                .accessibilityHidden(true)
        }
        .toolbar {
            ToolbarItem(placement: .principal) {
                Picker(localization.L(L10n.A11y.backupsSegment), selection: Binding(
                    get: { activePrimarySegment },
                    set: { navigation.backupsSegment = $0 }
                )) {
                    ForEach(Self.primarySegments, id: \.self) { segment in
                        Text(label(segment)).tag(segment)
                    }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .fixedSize()
            }

            if #available(macOS 26.1, *) {
                ToolbarItem {
                    recoverableFilesButton
                }
                .visibilityPriority(.low)

                ToolbarItem {
                    storageButton
                }
                .visibilityPriority(.low)

                DefaultToolbarItem(kind: .search, placement: .automatic)
            } else {
                ToolbarItemGroup {
                    recoverableFilesButton
                    storageButton
                }

                if #available(macOS 26.0, *) {
                    DefaultToolbarItem(kind: .search, placement: .automatic)
                }
            }
        }
        .onAppear {
            consumeConfigFocus()
            consumeSecondarySegment()
        }
        .onChange(of: navigation.pendingConfigBackupsFocus) { _, _ in consumeConfigFocus() }
        .onChange(of: navigation.backupsSegment) { _, _ in consumeSecondarySegment() }
        .sheet(isPresented: $showsRecoverableSheet) {
            recoverableFilesSheet
        }
        .sheet(isPresented: $showsStorageSheet) {
            storageSheet
        }
    }

    private var navigation: NavigationStore { vm.navigationStore }

    private var recoverableFilesButton: some View {
        Button {
            showsRecoverableSheet = true
        } label: {
            Label(localization.L(L10n.Backups.segmentFiles), systemImage: "doc.badge.clock")
        }
        .help(localization.L(L10n.Backups.segmentFiles))
    }

    private var storageButton: some View {
        Button {
            showsStorageSheet = true
        } label: {
            Label(localization.L(L10n.Maintenance.title), systemImage: "internaldrive")
        }
        .help(localization.L(L10n.Maintenance.title))
    }

    private var recoverableFilesSheet: some View {
        VStack(spacing: 0) {
            HStack {
                Text(localization.L(L10n.Backups.segmentFiles))
                    .font(.headline)
                    .accessibilityAddTraits(.isHeader)
                Spacer()
            }
            .padding(.horizontal, AppDesign.Spacing.xl)
            .padding(.vertical, AppDesign.Spacing.md)
            .background(.bar)
            Divider()
            RecoverableFilesView(viewModel: vm, localization: localization, search: $recoverableSearch)
            Divider()
            HStack {
                Button {
                    vm.scanRecoverableFiles()
                    vm.buildMaintenanceReport()
                } label: {
                    Label(localization.L(L10n.ModInstall.refreshBackups), systemImage: "arrow.clockwise")
                }
                .disabled(vm.isScanningRecoverableFiles)
                Spacer()
                Button(localization.L(L10n.Main.close)) {
                    showsRecoverableSheet = false
                }
                .keyboardShortcut(.cancelAction)
            }
            .padding(.horizontal, AppDesign.Spacing.xl)
            .padding(.vertical, AppDesign.Spacing.md)
            .background(.bar)
        }
        .frame(minWidth: 680, idealWidth: 780, minHeight: 420, idealHeight: 540)
    }

    private var storageSheet: some View {
        VStack(spacing: 0) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(localization.L(L10n.Maintenance.title))
                        .font(.headline)
                        .accessibilityAddTraits(.isHeader)
                    if let report = vm.maintenanceReport {
                        Text(String(format: localization.L(L10n.Maintenance.headerTotal),
                                    SharedFormatters.bytes(report.totalBytes)))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                Spacer()
            }
            .padding(.horizontal, AppDesign.Spacing.xl)
            .padding(.vertical, AppDesign.Spacing.md)
            .background(.bar)
            Divider()
            MaintenanceView(
                vm: vm,
                localization: localization,
                embedded: true,
                onOpenBackups: { target in
                    showsStorageSheet = false
                    navigation.backupsSegment = target
                }
            )
            Divider()
            HStack {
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
                }
                Spacer()
                Button(localization.L(L10n.Main.close)) {
                    showsStorageSheet = false
                }
                .keyboardShortcut(.cancelAction)
            }
            .padding(.horizontal, AppDesign.Spacing.xl)
            .padding(.vertical, AppDesign.Spacing.md)
            .background(.bar)
        }
        .frame(minWidth: 600, idealWidth: 680, minHeight: 460, idealHeight: 580)
    }

    private func consumeConfigFocus() {
        guard let folder = navigation.pendingConfigBackupsFocus else { return }
        configFilter = folder
        navigation.pendingConfigBackupsFocus = nil
    }

    private func consumeSecondarySegment() {
        switch navigation.backupsSegment {
        case .files:
            showsRecoverableSheet = true
            navigation.backupsSegment = .install
        case .storage:
            showsStorageSheet = true
            navigation.backupsSegment = .install
        case .install, .config:
            break
        }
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
