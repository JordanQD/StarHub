import SwiftUI

/// Mod Backups & Storage hub (MD-7):
/// - Install Backups & Config Backups in a concise 2-segment toolbar control,
///   each paired with a native right `.inspector` toggled via `sidebar.trailing`.
/// - Deleted-Mods Trash, Recoverable Files, and Storage & Cleanup separated into
///   focused on-demand toolbar sheets with clear responsibilities.
struct BackupsView: View {
    var vm: StarHubViewModel
    @ObservedObject var localization: LocalizationStore
    @State private var configFilter: String?
    @State private var searchText = ""
    @State private var searchPresented = false
    @State private var showInspector = true
    @State private var showsTrashSheet = false
    @State private var showsRecoverableSheet = false
    @State private var recoverableSearch = ""
    @State private var showsStorageSheet = false
    @AppStorage("configBackupsByDate") private var configByDate = false
    @State private var createConfigBackupTrigger = 0

    private static let primarySegments: [BackupsSegment] = [.install, .config]

    private var activePrimarySegment: BackupsSegment {
        navigation.backupsSegment == .config ? .config : .install
    }

    private var canCreateConfigBackup: Bool {
        !vm.gameDir.isEmpty && !vm.enabledMods.isEmpty
    }

    var body: some View {
        Group {
            switch activePrimarySegment {
            case .config:
                ModConfigBackupsView(vm: vm, localization: localization,
                                     modFilter: $configFilter, search: $searchText,
                                     showInspector: $showInspector,
                                     createTrigger: createConfigBackupTrigger)
            default:
                ModInstallBackupsView(vm: vm, localization: localization,
                                      search: $searchText,
                                      showInspector: $showInspector)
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

            if activePrimarySegment == .config {
                ToolbarItem {
                    Menu {
                        Picker(localization.L(L10n.A11y.configBackupsGrouping), selection: $configByDate) {
                            Text(localization.L(L10n.ModConfigBackups.byMod)).tag(false)
                            Text(localization.L(L10n.ModConfigBackups.byDate)).tag(true)
                        }
                        .pickerStyle(.inline)
                    } label: {
                        Label(localization.L(configByDate ? L10n.ModConfigBackups.byDate : L10n.ModConfigBackups.byMod),
                              systemImage: "rectangle.3.group")
                    }
                    .help(localization.L(L10n.A11y.configBackupsGrouping))
                }

                if #available(macOS 26.0, *) {
                    ToolbarSpacer(.fixed)
                }

                ToolbarItem {
                    Button {
                        createConfigBackupTrigger += 1
                    } label: {
                        Label(localization.L(L10n.ModConfigBackups.createBackup), systemImage: "plus")
                    }
                    .disabled(!canCreateConfigBackup)
                    .help(localization.L(L10n.ModConfigBackups.createBackup))
                }

                if #available(macOS 26.0, *) {
                    ToolbarSpacer(.fixed)
                }
            }

            if #available(macOS 26.1, *) {
                ToolbarItem {
                    trashButton
                }
                .visibilityPriority(.low)

                ToolbarItem {
                    recoverableFilesButton
                }
                .visibilityPriority(.low)

                ToolbarItem {
                    storageButton
                }
                .visibilityPriority(.low)

                ToolbarItem {
                    inspectorButton
                }

                DefaultToolbarItem(kind: .search, placement: .automatic)
            } else {
                ToolbarItemGroup {
                    trashButton
                    recoverableFilesButton
                    storageButton
                    inspectorButton
                }

                if #available(macOS 26.0, *) {
                    DefaultToolbarItem(kind: .search, placement: .automatic)
                }
            }
        }
        .onAppear {
            vm.refreshTrash()
            consumeConfigFocus()
            consumeSecondarySegment()
        }
        .onChange(of: navigation.pendingConfigBackupsFocus) { _, _ in consumeConfigFocus() }
        .onChange(of: navigation.backupsSegment) { _, _ in consumeSecondarySegment() }
        .sheet(isPresented: $showsTrashSheet) {
            ModTrashSheet(vm: vm, localization: localization)
        }
        .sheet(isPresented: $showsRecoverableSheet) {
            recoverableFilesSheet
        }
        .sheet(isPresented: $showsStorageSheet) {
            storageSheet
        }
    }

    private var navigation: NavigationStore { vm.navigationStore }

    private var trashButton: some View {
        Button {
            showsTrashSheet = true
        } label: {
            Label(localization.L(L10n.Maintenance.trashSectionTitle),
                  systemImage: vm.trashEvents.isEmpty ? "trash" : "trash.fill")
        }
        .help(localization.L(L10n.Maintenance.trashSectionTitle))
    }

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

    private var inspectorButton: some View {
        Button {
            showInspector.toggle()
        } label: {
            Label(localization.L(L10n.Mods.tabOverview), systemImage: "sidebar.trailing")
        }
        .help(localization.L(L10n.Mods.tabOverview))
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

/// Focused native macOS Sheet dedicated to the Deleted-Mods Trash: inspect
/// deleted batches, restore individual mods or whole batches, or empty trash.
private struct ModTrashSheet: View {
    var vm: StarHubViewModel
    @ObservedObject var localization: LocalizationStore
    @Environment(\.dismiss) private var dismiss

    private enum TrashConfirmation {
        case purgeAll(events: Int)
        case purgeEntry(event: String, entry: String)
    }

    @State private var confirmation: TrashConfirmation?

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(localization.L(L10n.Maintenance.trashSectionTitle))
                        .font(.headline)
                        .accessibilityAddTraits(.isHeader)
                    Text(localization.L(L10n.Maintenance.trashHint2))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
            }
            .padding(.horizontal, AppDesign.Spacing.xl)
            .padding(.vertical, AppDesign.Spacing.md)
            .background(.bar)
            Divider()

            if vm.trashEvents.isEmpty {
                ContentUnavailableView {
                    Label(localization.L(L10n.Maintenance.nothingToDo), systemImage: "trash")
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                Form {
                    MaintenanceTrashSection(
                        viewModel: vm,
                        localization: localization,
                        onPurgeAll: { confirmation = .purgeAll(events: $0) },
                        onPurgeEntry: { confirmation = .purgeEntry(event: $0, entry: $1) }
                    )
                }
                .formStyle(.grouped)
                .scrollContentBackground(.hidden)
            }

            Divider()
            HStack {
                Button {
                    vm.refreshTrash()
                } label: {
                    Label(localization.L(L10n.ModInstall.refreshBackups), systemImage: "arrow.clockwise")
                }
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
        .frame(minWidth: 540, idealWidth: 620, minHeight: 380, idealHeight: 480)
        .onAppear { vm.refreshTrash() }
        .alert(localization.L(L10n.Maintenance.trashSectionTitle),
               isPresented: Binding(get: { confirmation != nil },
                                    set: { if !$0 { confirmation = nil } }),
               presenting: confirmation) { pending in
            switch pending {
            case .purgeAll:
                Button(localization.L(L10n.Maintenance.confirmRemove), role: .destructive) {
                    vm.purgeAllTrash()
                }
                Button(localization.L(L10n.Maintenance.cancel), role: .cancel) { }
            case .purgeEntry(let event, let entry):
                Button(localization.L(L10n.Maintenance.confirmRemove), role: .destructive) {
                    vm.purgeTrashEntry(event: event, entry: entry)
                }
                Button(localization.L(L10n.Maintenance.cancel), role: .cancel) { }
            }
        } message: { pending in
            switch pending {
            case .purgeAll(let events):
                Text(String(format: localization.L(L10n.Maintenance.trashPurgeAllMessage), events))
            case .purgeEntry(_, let entry):
                Text(String(format: localization.L(L10n.Maintenance.trashPurgeOneMessage), entry))
            }
        }
    }
}

// MARK: - Finder-Style Inspector Building Blocks

/// Finder preview-pane metadata row: muted secondary label on the leading edge,
/// crisp primary value on the trailing edge.
struct FinderInspectorInfoRow: View {
    let label: String
    let value: String

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: AppDesign.Spacing.sm) {
            Text(label)
                .font(.callout)
                .foregroundStyle(.secondary)
            Spacer(minLength: AppDesign.Spacing.sm)
            Text(value)
                .font(.callout)
                .foregroundStyle(.primary)
                .monospacedDigit()
                .multilineTextAlignment(.trailing)
                .lineLimit(2)
        }
        .padding(.vertical, 5)
    }
}
