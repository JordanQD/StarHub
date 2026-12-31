import SwiftUI

// MARK: - Save Table Entry & Sort Comparator

private struct SaveTableEntry: Identifiable {
    var id: String { save.id }
    let save: SaveGameInfo
    let tag: String
    let dayText: String
    let dayOrdinal: Int
}

private struct SaveTableSort: SortComparator {
    enum Column: Hashable { case name, farm, day, money, totalEarned, lastPlayed }
    let column: Column
    var order: SortOrder = .forward

    func compare(_ lhs: SaveTableEntry, _ rhs: SaveTableEntry) -> ComparisonResult {
        let base: ComparisonResult = switch column {
        case .name:        lhs.save.playerName.localizedCaseInsensitiveCompare(rhs.save.playerName)
        case .farm:        lhs.save.farmName.localizedCaseInsensitiveCompare(rhs.save.farmName)
        case .day:         compareScalar(lhs.dayOrdinal, rhs.dayOrdinal)
        case .money:       compareScalar(lhs.save.money, rhs.save.money)
        case .totalEarned: compareScalar(lhs.save.totalMoneyEarned, rhs.save.totalMoneyEarned)
        case .lastPlayed:  lhs.save.lastModified.compare(rhs.save.lastModified)
        }
        guard order == .reverse else { return base }
        switch base {
        case .orderedAscending:  return .orderedDescending
        case .orderedDescending: return .orderedAscending
        case .orderedSame:       return .orderedSame
        }
    }

    private func compareScalar<T: Comparable>(_ a: T, _ b: T) -> ComparisonResult {
        if a < b { return .orderedAscending }
        if a > b { return .orderedDescending }
        return .orderedSame
    }
}

private enum SavesConfirmation: Identifiable {
    case deleteSaves([SaveGameInfo])
    case restoreBackup(SaveBackup, parent: SaveGameInfo)
    case deleteBackup(SaveBackup)

    var id: String {
        switch self {
        case .deleteSaves(let saves):       return "del-saves-\(saves.map(\.id).joined(separator: ","))"
        case .restoreBackup(let backup, _): return "restore-\(backup.id)"
        case .deleteBackup(let backup):     return "del-backup-\(backup.id)"
        }
    }
}

// MARK: - SavesView (Flat Table + Native macOS Inspector)

struct SavesView: View {
    @Bindable var vm: StarHubViewModel
    @ObservedObject var localization: LocalizationStore
    @Binding var currentTab: SidebarDestination

    @AppStorage("savesInspectorShown") private var showsInspector = true
    @State private var searchText = ""
    @State private var searchPresented = false
    @State private var selectedSaveIDs: Set<String> = []
    @State private var tableSortOrder = [SaveTableSort(column: .lastPlayed, order: .reverse)]
    @State private var confirmation: SavesConfirmation?
    @State private var saveSizes: [String: Int64] = [:]
    @State private var diskAvailableBytes: Int64?
    @State private var backupsBySave: [String: [SaveBackup]] = [:]
    @State private var editingNoteBackup: SaveBackup?
    @State private var noteRevision = 0

    /// All playable saves flattened (copies & branches are independent saves).
    private var allPlayableSaves: [SaveGameInfo] {
        let base = flatten(vm.savesHierarchy)
        guard !searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return base
        }
        return base.filter {
            $0.playerName.localizedCaseInsensitiveContains(searchText) ||
            $0.farmName.localizedCaseInsensitiveContains(searchText)
        }
    }

    private var selectedSave: SaveGameInfo? {
        guard selectedSaveIDs.count == 1, let id = selectedSaveIDs.first else { return nil }
        return resolveSave(id: id)
    }

    var body: some View {
        VStack(spacing: 0) {
            if vm.saves.isEmpty {
                ContentUnavailableView(
                    localization.L(L10n.Saves.noSaves),
                    systemImage: "folder.badge.questionmark"
                )
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                savesTable
            }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if !vm.saves.isEmpty {
                savesStatusBar
                    .background(.bar)
            }
        }
        .background(AppDesign.Color.windowBg)
        .inspector(isPresented: $showsInspector) {
            saveInspector
                .inspectorColumnWidth(min: 280, ideal: 300, max: 380)
        }
        .navigationSubtitle(headerSummary ?? "")
        .searchable(text: $searchText, isPresented: $searchPresented,
                    placement: .toolbar, prompt: localization.L(L10n.Saves.searchPlaceholder))
        .background {
            Button(localization.L(L10n.Saves.searchPlaceholder)) { searchPresented = true }
                .keyboardShortcut("f", modifiers: .command)
                .opacity(0)
                .accessibilityHidden(true)
        }
        .toolbar {
            savesToolbar
        }
        .task(id: vm.saves.map(\.folderName)) {
            async let sizes: Void = measureSaveSizes()
            async let backups: Void = reloadAllBackups()
            _ = await (sizes, backups)
        }
        .onAppear { consumePendingSaveFocus() }
        .onChange(of: vm.navigationStore.pendingSaveFocus) { _, _ in consumePendingSaveFocus() }
        .sheet(item: $vm.saveToDuplicate) { save in
            DuplicateSaveSheet(vm: vm, localization: localization, save: save)
        }
        .sheet(item: $vm.backupToBranch) { backup in
            BranchBackupSheet(vm: vm, localization: localization, backup: backup)
        }
        .sheet(item: $editingNoteBackup) { backup in
            SaveBackupNoteSheet(
                vm: vm,
                localization: localization,
                backup: backup,
                onSaved: {
                    noteRevision += 1
                    vm.showToast(message: localization.L(L10n.Saves.noteSaved))
                }
            )
        }
        .alert(confirmationTitle,
               isPresented: Binding(get: { confirmation != nil },
                                    set: { if !$0 { confirmation = nil } }),
               presenting: confirmation) { pending in
            switch pending {
            case .deleteSaves(let saves):
                Button(localization.L(L10n.Saves.deleteSave), role: .destructive) {
                    Task {
                        for save in saves {
                            await vm.deleteSave(info: save)
                        }
                        selectedSaveIDs.subtract(saves.map(\.id))
                    }
                }
            case .restoreBackup(let backup, let parent):
                Button(localization.L(L10n.Saves.restore), role: .destructive) {
                    Task { await vm.restoreBackup(backup: backup, info: parent) }
                }
            case .deleteBackup(let backup):
                Button(localization.L(L10n.Saves.deleteBackup), role: .destructive) {
                    Task {
                        if await vm.deleteBackup(backup) {
                            await reloadAllBackups()
                            vm.showToast(message: localization.L(L10n.Saves.backupDeleted))
                        }
                    }
                }
            }
            Button(localization.L(L10n.Saves.cancel), role: .cancel) {}
        } message: { pending in
            switch pending {
            case .deleteSaves:
                Text(localization.L(L10n.Saves.confirmDeleteSaveMsg))
            case .restoreBackup:
                Text(localization.L(vm.isGameRunning()
                                    ? L10n.Saves.confirmRestoreMsgGameRunning
                                    : L10n.Saves.confirmRestoreMsg))
            case .deleteBackup:
                Text(localization.L(L10n.Saves.confirmDeleteBackupMsg))
            }
        }
    }

    // MARK: - Flat Native Table

    private var savesTable: some View {
        let entries = allPlayableSaves.map(makeEntry).sorted(using: tableSortOrder)

        return Table(entries, selection: $selectedSaveIDs, sortOrder: $tableSortOrder) {
            TableColumn(localization.L(L10n.Saves.farmName), sortUsing: SaveTableSort(column: .farm)) { row in
                HStack(spacing: 7) {
                    Image(systemName: "leaf.fill")
                        .foregroundStyle(.tint)
                        .frame(width: 16, alignment: .center)
                    if !row.tag.isEmpty {
                        Text(row.tag)
                    }
                    Text(row.save.farmName)
                        .lineLimit(1)
                        .truncationMode(.middle)
                        .help(row.save.farmName)
                }
            }
            .width(min: 130, ideal: 190)

            TableColumn(localization.L(L10n.Saves.characterName), sortUsing: SaveTableSort(column: .name)) { row in
                Text(row.save.playerName)
                    .lineLimit(1)
                    .truncationMode(.middle)
                    .help(row.save.playerName)
            }
            .width(min: 100, ideal: 150)

            TableColumn(localization.L(L10n.Saves.colDay), sortUsing: SaveTableSort(column: .day)) { row in
                Text(row.dayText)
                    .lineLimit(1)
                    .foregroundStyle(.secondary)
                    .help(row.dayText)
            }
            .width(min: 105, ideal: 140)

            TableColumn(localization.L(L10n.Saves.money), sortUsing: SaveTableSort(column: .money)) { row in
                Text(SaveRow.moneyText(row.save.money))
                    .monospacedDigit()
                    .lineLimit(1)
            }
            .width(min: 70, ideal: 95)

            TableColumn(localization.L(L10n.Saves.totalMoneyEarned), sortUsing: SaveTableSort(column: .totalEarned)) { row in
                Text(SaveRow.moneyText(row.save.totalMoneyEarned))
                    .monospacedDigit()
                    .lineLimit(1)
            }
            .width(min: 80, ideal: 105)

            TableColumn(localization.L(L10n.Saves.sortLastPlayed), sortUsing: SaveTableSort(column: .lastPlayed)) { row in
                Text(row.save.lastModified, format: .dateTime.year().month(.abbreviated).day())
                    .lineLimit(1)
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
            }
            .width(min: 95, ideal: 120)
        }
        .contextMenu(forSelectionType: String.self) { ids in
            let targets = ids.compactMap(resolveSave(id:))
            if targets.count == 1, let save = targets.first {
                Button {
                    createBackup(for: save)
                } label: {
                    Label(localization.L(L10n.Saves.backupLabel), systemImage: "plus.circle")
                }
                .disabled(vm.isSaveOperationRunning)

                Divider()

                Button { vm.saveToDuplicate = save } label: {
                    Label(localization.L(L10n.Saves.duplicate), systemImage: "doc.on.doc")
                }

                Button { vm.openSaveInFinder(info: save) } label: {
                    Label(localization.L(L10n.Saves.openFolder), systemImage: "folder")
                }

                Divider()

                Button(role: .destructive) {
                    confirmation = .deleteSaves([save])
                } label: {
                    Label(localization.L(L10n.Saves.deleteSave), systemImage: "trash")
                }
                .disabled(vm.isSaveOperationRunning)
            } else if targets.count > 1 {
                Button {
                    createBackups(for: targets)
                } label: {
                    Label("\(localization.L(L10n.Saves.backupLabel)) (\(targets.count))", systemImage: "plus.circle")
                }
                .disabled(vm.isSaveOperationRunning)

                Button {
                    NSWorkspace.shared.activateFileViewerSelecting(targets.map { $0.fileURL.deletingLastPathComponent() })
                } label: {
                    Label(localization.L(L10n.Saves.openFolder), systemImage: "folder")
                }

                Divider()

                Button(role: .destructive) {
                    confirmation = .deleteSaves(targets)
                } label: {
                    Label("\(localization.L(L10n.Saves.deleteSave)) (\(targets.count))", systemImage: "trash")
                }
                .disabled(vm.isSaveOperationRunning)
            }
        } primaryAction: { _ in
            showsInspector = true
        }
        .onKeyPress(.return) {
            guard selectedSave != nil else { return .ignored }
            showsInspector = true
            return .handled
        }
        .onExitCommand { selectedSaveIDs = [] }
    }

    // MARK: - Native Right Inspector

    @ViewBuilder
    private var saveInspector: some View {
        let _ = noteRevision
        if let save = selectedSave {
            let backups = backupsBySave[save.folderName] ?? []
            Form {
                Section {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(save.farmName)
                            .font(.headline)
                            .lineLimit(1)
                        Text("\(save.playerName) · \(formattedDay(save))")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                    .padding(.vertical, 2)
                }

                Section {
                    if backups.isEmpty {
                        Text(localization.L(L10n.Saves.noBackups))
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(backups) { backup in
                            inspectorBackupRow(backup, parent: save)
                        }
                    }
                } header: {
                    HStack {
                        Text(localization.L(L10n.Saves.timeline))
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.primary)
                        Spacer()
                        Button {
                            createBackup(for: save)
                        } label: {
                            Image(systemName: "plus")
                                .foregroundStyle(.primary)
                        }
                        .buttonStyle(.borderless)
                        .disabled(vm.isSaveOperationRunning)
                        .help(localization.L(L10n.Saves.backupLabel))
                    }
                }

                SavePausedFootprintSection(vm: vm, localization: localization, save: save, currentTab: $currentTab)
                SaveAbsentModsSection(vm: vm, localization: localization, save: save)
            }
            .formStyle(.grouped)
            .scrollContentBackground(.hidden)
            .id(save.folderName)
        } else {
            ContentUnavailableView {
                Label(localization.L(L10n.Saves.saves), systemImage: "leaf")
            } description: {
                Text(localization.L(L10n.Saves.inspectorEmpty))
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    private func inspectorBackupRow(_ backup: SaveBackup, parent: SaveGameInfo) -> some View {
        let note = vm.getNote(for: backup.folderPath.lastPathComponent)
        return LabeledContent {
            HStack(spacing: AppDesign.Spacing.xs) {
                Button(localization.L(L10n.Saves.restore)) {
                    confirmation = .restoreBackup(backup, parent: parent)
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
                .disabled(vm.isSaveOperationRunning)

                Menu {
                    Button {
                        vm.backupToBranch = backup
                    } label: {
                        Label(localization.L(L10n.Saves.branch), systemImage: "arrow.triangle.branch")
                    }

                    Button {
                        editingNoteBackup = backup
                    } label: {
                        Label(localization.L(L10n.Saves.editNoteHint), systemImage: "pencil")
                    }

                    Divider()

                    Button(role: .destructive) {
                        confirmation = .deleteBackup(backup)
                    } label: {
                        Label(localization.L(L10n.Saves.deleteBackup), systemImage: "trash")
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                        .foregroundStyle(.secondary)
                }
                .menuStyle(.borderlessButton)
                .menuIndicator(.hidden)
                .fixedSize()
            }
        } label: {
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 4) {
                    if !note.tag.isEmpty {
                        Text(note.tag)
                    }
                    Text(relativeLabel(for: backup.timestamp))
                        .fontWeight(.medium)
                        .lineLimit(1)
                }
                Text(backup.timestamp, format: .dateTime.year().month(.abbreviated).day().hour().minute())
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
                if !note.note.isEmpty {
                    Text(note.note)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }
            }
        }
        .contextMenu {
            Button(localization.L(L10n.Saves.restore)) {
                confirmation = .restoreBackup(backup, parent: parent)
            }
            Button(localization.L(L10n.Saves.branch)) {
                vm.backupToBranch = backup
            }
            Button(localization.L(L10n.Saves.editNoteHint)) {
                editingNoteBackup = backup
            }
            Divider()
            Button(localization.L(L10n.Saves.deleteBackup), role: .destructive) {
                confirmation = .deleteBackup(backup)
            }
        }
    }

    // MARK: - Actions & Data Loading

    private func createBackup(for save: SaveGameInfo) {
        Task {
            if await vm.createBackup(info: save) {
                await reloadAllBackups()
                showsInspector = true
                vm.showToast(message: localization.L(L10n.Saves.backupCreated))
            }
        }
    }

    private func createBackups(for saves: [SaveGameInfo]) {
        Task {
            var created = 0
            for save in saves {
                if await vm.createBackup(info: save) {
                    created += 1
                }
            }
            if created > 0 {
                await reloadAllBackups()
                vm.showToast(message: localization.L(L10n.Saves.backupCreated))
            }
        }
    }

    private func reloadAllBackups() async {
        let saves = flatten(vm.savesHierarchy)
        let fetched = await Task.detached(priority: .utility) { () -> [String: [SaveBackup]] in
            var map: [String: [SaveBackup]] = [:]
            for save in saves {
                let list = SaveManager.shared.listBackups(for: save)
                if !list.isEmpty {
                    map[save.folderName] = list
                }
            }
            return map
        }.value
        backupsBySave = fetched
    }

    private func consumePendingSaveFocus() {
        guard let folderName = vm.navigationStore.pendingSaveFocus else { return }
        vm.navigationStore.pendingSaveFocus = nil
        if let save = vm.saves.first(where: { $0.folderName == folderName }) {
            selectedSaveIDs = [save.id]
            showsInspector = true
        }
    }

    // MARK: - Entry & Formatting Helpers

    private func makeEntry(_ save: SaveGameInfo) -> SaveTableEntry {
        SaveTableEntry(
            save: save,
            tag: vm.getNote(for: save.folderName).tag,
            dayText: formattedDay(save),
            dayOrdinal: dayOrdinal(save)
        )
    }

    private func formattedDay(_ save: SaveGameInfo) -> String {
        String(format: localization.L(L10n.Saves.yearDayFormat),
               save.year, localization.L(save.seasonName), save.day)
    }

    private func relativeLabel(for date: Date) -> String {
        let seconds = Date().timeIntervalSince(date)
        if seconds < 60 {
            return localization.L(L10n.Saves.relativeJustNow)
        }
        if seconds < 3600 {
            return localization.plural(L10n.Saves.relativeMinutesAgo, Int(seconds / 60))
        }
        if seconds < 86400 {
            return localization.plural(L10n.Saves.relativeHoursAgo, Int(seconds / 3600))
        }
        return localization.plural(L10n.Saves.relativeDaysAgo, Int(seconds / 86400))
    }

    private func dayOrdinal(_ save: SaveGameInfo) -> Int {
        let seasonRank: Int = switch save.seasonName {
        case L10n.Saves.spring: 0
        case L10n.Saves.summer: 1
        case L10n.Saves.fall:   2
        case L10n.Saves.winter: 3
        default:                0
        }
        return save.year * 1_000 + seasonRank * 100 + save.day
    }

    private func resolveSave(id: String) -> SaveGameInfo? {
        if let found = vm.saves.first(where: { $0.id == id }) { return found }
        return flatten(vm.savesHierarchy).first(where: { $0.id == id })
    }

    private func flatten(_ nodes: [SaveNode]) -> [SaveGameInfo] {
        nodes.flatMap { [$0.info] + flatten($0.children) }
    }

    // MARK: - Toolbar

    @ToolbarContentBuilder
    private var savesToolbar: some ToolbarContent {
        ToolbarItemGroup {
            if let selected = selectedSave {
                Button {
                    createBackup(for: selected)
                } label: {
                    if vm.isSaveOperationRunning {
                        ProgressView().controlSize(.small)
                    } else {
                        Label(localization.L(L10n.Saves.backupLabel), systemImage: "plus")
                    }
                }
                .disabled(vm.isSaveOperationRunning)
                .help(localization.L(L10n.Saves.backupLabel))
            }

            Menu {
                Picker(localization.L(L10n.Saves.filterTag), selection: $vm.saveFilterTag) {
                    Label(localization.L(L10n.Saves.filterAll), systemImage: "tray.2").tag("")
                    ForEach(vm.availableFilterTags, id: \.self) { tag in
                        Text(tag).tag(tag)
                    }
                }
                .pickerStyle(.inline)
            } label: {
                Label(
                    vm.saveFilterTag.isEmpty ? localization.L(L10n.Saves.filterTag) : vm.saveFilterTag,
                    systemImage: vm.saveFilterTag.isEmpty ? "tag" : "tag.fill"
                )
            }
            .help(vm.saveFilterTag.isEmpty ? localization.L(L10n.Saves.filterTag) : vm.saveFilterTag)

            Button {
                vm.reloadSaves()
                Task { await reloadAllBackups() }
            } label: {
                Label(localization.L(L10n.Saves.reloadHint), systemImage: "arrow.clockwise")
            }
            .help(localization.L(L10n.Saves.reloadHint))

            SavesDataActions(vm: vm, localization: localization)
        }

        if #available(macOS 26.0, *) {
            DefaultToolbarItem(kind: .search, placement: .automatic)
        }

        ToolbarItem(placement: .automatic) {
            Button {
                showsInspector.toggle()
            } label: {
                Label(localization.L(L10n.Saves.inspectorToggle), systemImage: "sidebar.trailing")
            }
            .help(localization.L(L10n.Saves.inspectorToggle))
        }
    }

    // MARK: - Status Bar & Helpers

    private var confirmationTitle: String {
        switch confirmation {
        case .deleteSaves:   return localization.L(L10n.Saves.confirmDeleteSave)
        case .restoreBackup: return localization.L(L10n.Saves.confirmRestore)
        case .deleteBackup:  return localization.L(L10n.Saves.confirmDeleteBackup)
        case nil:            return ""
        }
    }

    private var savesStatusBar: some View {
        let all = allPlayableSaves
        let selected = all.filter { selectedSaveIDs.contains($0.id) }
        let count = selected.isEmpty
            ? localization.plural(L10n.Mods.statusItems, all.count)
            : String(format: localization.L(L10n.Mods.statusSelection),
                     selected.count.formatted(), all.count.formatted())
        let target = selected.isEmpty ? all : selected
        let measured = target.compactMap { saveSizes[$0.folderName] }
        let occupied = !target.isEmpty && measured.count == target.count ? String(
            format: localization.L(selected.isEmpty ? L10n.Mods.statusOccupied : L10n.Mods.statusSelectionOccupied),
            SharedFormatters.bytes(measured.reduce(0, +))) : nil
        let available = diskAvailableBytes.map {
            String(format: localization.L(L10n.Mods.statusAvailable), SharedFormatters.bytes($0))
        }
        let status = [count, occupied, available].compactMap { $0 }.joined(separator: " · ")
        return VStack(spacing: 0) {
            Divider()
            Text(status)
                .font(.caption)
                .foregroundStyle(.secondary)
                .monospacedDigit()
                .multilineTextAlignment(.center)
                .padding(.horizontal, AppDesign.Spacing.xl)
                .padding(.vertical, 5)
                .frame(maxWidth: .infinity)
        }
    }

    private func measureSaveSizes() async {
        let folders = vm.saves.map(\.folderName)
        let savesRoot = URL(fileURLWithPath: NSHomeDirectory())
            .appendingPathComponent(".config/StardewValley/Saves", isDirectory: true)
        let result = await Task.detached(priority: .utility) { () -> ([String: Int64], Int64?) in
            let fm = FileManager.default
            var sizes: [String: Int64] = [:]
            for folder in folders {
                let url = savesRoot.appendingPathComponent(folder, isDirectory: true)
                var total: Int64 = 0
                if let enumerator = fm.enumerator(
                    at: url,
                    includingPropertiesForKeys: [.fileSizeKey, .isRegularFileKey],
                    options: []
                ) {
                    while let fileURL = enumerator.nextObject() as? URL {
                        if let vals = try? fileURL.resourceValues(forKeys: [.fileSizeKey, .isRegularFileKey]),
                           vals.isRegularFile == true,
                           let size = vals.fileSize {
                            total += Int64(size)
                        }
                    }
                }
                sizes[folder] = total
            }
            let avail = ModsFolderSizer.availableBytes(on: savesRoot)
            return (sizes, avail)
        }.value
        saveSizes = result.0
        diskAvailableBytes = result.1
    }

    private var headerSummary: String? {
        let farms = allPlayableSaves
        guard let last = farms.max(by: { $0.lastModified < $1.lastModified }) else { return nil }
        return String(format: localization.L(L10n.Saves.headerSummary),
                      Int64(farms.count), last.playerName, last.farmName)
    }
}

// MARK: - Native Backup Note Sheet

private struct SaveBackupNoteSheet: View {
    var vm: StarHubViewModel
    @ObservedObject var localization: LocalizationStore
    let backup: SaveBackup
    let onSaved: () -> Void
    @Environment(\.dismiss) private var dismiss

    @State private var noteTag: String
    @State private var noteText: String

    private static let availableTags = ["", "⭐", "🏆", "🧪", "❤️", "💎", "📅"]

    init(vm: StarHubViewModel, localization: LocalizationStore, backup: SaveBackup, onSaved: @escaping () -> Void) {
        self.vm = vm
        self.localization = localization
        self.backup = backup
        self.onSaved = onSaved
        let existing = vm.getNote(for: backup.folderPath.lastPathComponent)
        _noteTag = State(initialValue: existing.tag)
        _noteText = State(initialValue: existing.note)
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text(localization.L(L10n.Saves.editNoteHint))
                    .font(.headline)
                Spacer()
            }
            .padding(.horizontal, AppDesign.Spacing.xl)
            .padding(.vertical, AppDesign.Spacing.md)
            .background(.bar)
            Divider()

            Form {
                Picker(localization.L(L10n.Saves.tag), selection: $noteTag) {
                    ForEach(Self.availableTags, id: \.self) { tag in
                        Text(tag.isEmpty ? "—" : tag).tag(tag)
                    }
                }
                TextField(localization.L(L10n.Saves.noteLabel), text: $noteText,
                          prompt: Text(localization.L(L10n.Saves.saveNote)))
                    .onSubmit(save)
            }
            .formStyle(.grouped)
            .scrollContentBackground(.hidden)

            Divider()
            HStack {
                Spacer()
                Button(localization.L(L10n.Saves.cancel)) {
                    dismiss()
                }
                .keyboardShortcut(.cancelAction)

                Button(localization.L(L10n.Profiles.save), action: save)
                    .buttonStyle(.borderedProminent)
                    .keyboardShortcut(.defaultAction)
            }
            .padding(.horizontal, AppDesign.Spacing.xl)
            .padding(.vertical, AppDesign.Spacing.md)
            .background(.bar)
        }
        .frame(width: 420, height: 220)
    }

    private func save() {
        vm.setNote(for: backup.folderPath.lastPathComponent, tag: noteTag, note: noteText)
        onSaved()
        dismiss()
    }
}
