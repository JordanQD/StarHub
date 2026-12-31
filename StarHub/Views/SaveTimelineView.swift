import SwiftUI

/// Single `.alert` presenter for restore & delete confirmations in `SaveTimelineView`.
private enum SaveTimelineConfirmation: Identifiable {
    case restore(SaveBackup)
    case delete(SaveBackup)

    var id: String {
        switch self {
        case .restore(let backup): return "restore-\(backup.id)"
        case .delete(let backup): return "delete-\(backup.id)"
        }
    }
}

/// Native macOS grouped `Form` backup history list for a save game.
struct SaveTimelineView: View {
    @Bindable var vm: StarHubViewModel
    @ObservedObject var localization: LocalizationStore
    let save: SaveGameInfo
    var refreshToken: Int = 0

    @State private var backups: [SaveBackup] = []
    @State private var confirmation: SaveTimelineConfirmation?

    var body: some View {
        Group {
            if backups.isEmpty {
                ContentUnavailableView(
                    localization.L(L10n.Saves.noBackups),
                    systemImage: "clock.badge.xmark"
                )
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                Form {
                    Section {
                        ForEach(backups) { backup in
                            BackupRow(
                                vm: vm,
                                localization: localization,
                                backup: backup,
                                onRestore: { confirmation = .restore(backup) },
                                onDelete: { confirmation = .delete(backup) }
                            )
                        }
                    } header: {
                        Text(localization.L(L10n.Saves.timeline))
                    }
                }
                .formStyle(.grouped)
                .scrollContentBackground(.hidden)
            }
        }
        .background(AppDesign.Color.windowBg)
        .onAppear { loadBackups() }
        .onChange(of: refreshToken) { _, _ in loadBackups() }
        .alert(confirmationTitle,
               isPresented: Binding(get: { confirmation != nil },
                                    set: { if !$0 { confirmation = nil } }),
               presenting: confirmation) { pending in
            switch pending {
            case .restore(let backup):
                Button(localization.L(L10n.Saves.restore), role: .destructive) {
                    Task { await vm.restoreBackup(backup: backup, info: save) }
                }
            case .delete(let backup):
                Button(localization.L(L10n.Saves.deleteBackup), role: .destructive) {
                    Task {
                        if await vm.deleteBackup(backup) {
                            loadBackups()
                        }
                    }
                }
            }
            Button(localization.L(L10n.Saves.cancel), role: .cancel) {}
        } message: { pending in
            switch pending {
            case .restore:
                Text(localization.L(vm.isGameRunning() ? L10n.Saves.confirmRestoreMsgGameRunning
                                             : L10n.Saves.confirmRestoreMsg))
            case .delete:
                Text(localization.L(L10n.Saves.confirmDeleteBackupMsg))
            }
        }
        .sheet(item: $vm.backupToBranch) { backup in
            BranchBackupSheet(vm: vm, localization: localization, backup: backup)
        }
    }

    private var confirmationTitle: String {
        switch confirmation {
        case .restore: return localization.L(L10n.Saves.confirmRestore)
        case .delete: return localization.L(L10n.Saves.confirmDeleteBackup)
        case nil: return ""
        }
    }

    private func loadBackups() {
        vm.listBackups(for: save) { fetched in
            Task { @MainActor in
                backups = fetched
            }
        }
    }
}

private struct BackupRow: View {
    var vm: StarHubViewModel
    @ObservedObject var localization: LocalizationStore
    let backup: SaveBackup
    let onRestore: () -> Void
    let onDelete: () -> Void

    @State private var noteTag: String
    @State private var noteText: String
    @State private var isEditingNote = false

    private static let availableTags = ["", "⭐", "🏆", "🧪", "❤️", "💎", "📅"]

    init(vm: StarHubViewModel,
         localization: LocalizationStore,
         backup: SaveBackup,
         onRestore: @escaping () -> Void,
         onDelete: @escaping () -> Void) {
        self.vm = vm
        self.localization = localization
        self.backup = backup
        self.onRestore = onRestore
        self.onDelete = onDelete

        let note = vm.getNote(for: backup.folderPath.lastPathComponent)
        _noteTag = State(initialValue: note.tag)
        _noteText = State(initialValue: note.note)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: AppDesign.Spacing.sm) {
            LabeledContent {
                HStack(spacing: AppDesign.Spacing.sm) {
                    Button(localization.L(L10n.Saves.restore), action: onRestore)
                        .buttonStyle(.bordered)
                        .controlSize(.small)

                    Menu {
                        Button {
                            vm.backupToBranch = backup
                        } label: {
                            Label(localization.L(L10n.Saves.branch), systemImage: "arrow.triangle.branch")
                        }

                        Button {
                            isEditingNote.toggle()
                        } label: {
                            Label(localization.L(L10n.Saves.editNoteHint), systemImage: "pencil")
                        }

                        Divider()

                        Button(role: .destructive, action: onDelete) {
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
                    HStack(spacing: AppDesign.Spacing.xs) {
                        if !noteTag.isEmpty && !isEditingNote {
                            Text(noteTag)
                        }
                        Text(relativeLabel)
                            .fontWeight(.medium)
                        Text("·")
                            .foregroundStyle(.tertiary)
                        Text(backup.timestamp, format: .dateTime.year().month(.abbreviated).day().hour().minute())
                            .font(.callout)
                            .foregroundStyle(.secondary)
                            .monospacedDigit()
                    }

                    if !noteText.isEmpty && !isEditingNote {
                        Text(noteText)
                            .font(.callout)
                            .foregroundStyle(.secondary)
                            .lineLimit(2)
                    }
                }
            }

            if isEditingNote {
                HStack(spacing: AppDesign.Spacing.sm) {
                    Picker(localization.L(L10n.Saves.tag), selection: $noteTag) {
                        ForEach(Self.availableTags, id: \.self) { tag in
                            Text(tag.isEmpty ? "—" : tag).tag(tag)
                        }
                    }
                    .labelsHidden()
                    .frame(width: 64)

                    TextField(localization.L(L10n.Saves.saveNote), text: $noteText)
                        .textFieldStyle(.roundedBorder)
                        .onSubmit(saveNote)

                    Button(localization.L(L10n.Saves.cancel)) {
                        let note = vm.getNote(for: backup.folderPath.lastPathComponent)
                        noteTag = note.tag
                        noteText = note.note
                        isEditingNote = false
                    }
                    .controlSize(.small)

                    Button(localization.L(L10n.Profiles.save), action: saveNote)
                        .buttonStyle(.borderedProminent)
                        .controlSize(.small)
                }
                .padding(.top, 2)
            }
        }
        .padding(.vertical, 2)
        .contextMenu {
            Button(localization.L(L10n.Saves.restore), action: onRestore)
            Button(localization.L(L10n.Saves.branch)) {
                vm.backupToBranch = backup
            }
            Button(localization.L(L10n.Saves.editNoteHint)) {
                isEditingNote.toggle()
            }
            Divider()
            Button(localization.L(L10n.Saves.deleteBackup), role: .destructive, action: onDelete)
        }
    }

    private func saveNote() {
        vm.setNote(for: backup.folderPath.lastPathComponent, tag: noteTag, note: noteText)
        isEditingNote = false
    }

    private var relativeLabel: String {
        let seconds = Date().timeIntervalSince(backup.timestamp)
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
}
