import SwiftUI

struct SaveDetailView: View {
    var viewModel: StarHubTHViewModel
    @ObservedObject var localization: LocalizationStore
    let save: SaveGameInfo
    @Binding var currentTab: SidebarDestination
    @State private var backupRefreshToken = 0
    @State private var confirmation: Confirmation?
    @State private var pendingSaveAction: (() -> Void)?

    private enum Confirmation { case staleEdit, discardChanges }

    var body: some View {
        let navigation = viewModel.navigationStore
        VStack(spacing: 0) {
            ZStack {
                if let session = navigation.editSession {
                    shown(.details, navigation.saveSegment) {
                        SaveEditorView(vm: viewModel, localization: localization, session: session,
                                       currentTab: $currentTab,
                                       onClose: { close(session) })
                    }
                    shown(.chests, navigation.saveSegment) {
                        SaveChestsView(session: session, localization: localization)
                    }
                }
                shown(.mods, navigation.saveSegment) { modsSegment }
                shown(.history, navigation.saveSegment) {
                    SaveTimelineView(vm: viewModel, localization: localization, save: save,
                                     refreshToken: backupRefreshToken)
                }
            }
            if let session = navigation.editSession,
               navigation.saveSegment == .details || navigation.saveSegment == .chests || session.changeCount > 0 {
                footer(session)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .navigationSubtitle(save.farmName)
        .toolbar {
            ToolbarItem(placement: .principal) {
                Picker(localization.L(L10n.Saves.saves), selection: Binding(
                    get: { navigation.saveSegment },
                    set: { navigation.saveSegment = $0 }
                )) {
                    ForEach(SaveSegment.allCases, id: \.self) { segment in
                        Text(label(segment)).tag(segment)
                    }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .fixedSize()
            }

            if navigation.saveSegment == .history {
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        Task {
                            if await viewModel.createBackup(info: save) {
                                backupRefreshToken += 1
                            }
                        }
                    } label: {
                        if viewModel.isSaveOperationRunning {
                            ProgressView().controlSize(.small)
                        } else {
                            Label(localization.L(L10n.Saves.backupLabel), systemImage: "plus")
                        }
                    }
                    .prominentToolbarAction()
                    .disabled(viewModel.isSaveOperationRunning)
                    .help(localization.L(L10n.Saves.backupLabel))
                }
            }
        }
        // Load game item catalog, icon sheets, and Content Patcher mod objects off main thread once per session.
        .task(id: navigation.editSession.map(ObjectIdentifier.init)) {
            guard let session = navigation.editSession else { return }
            let gameDir = viewModel.gameDir, appLanguage = localization.currentLanguage
            let mods = viewModel.mods
            let modsRoot = GameCatalog.modsFolder(gameDir: gameDir)?.path
            await session.loadCatalog({ GameCatalog.load(gameDir: gameDir, appLanguage: appLanguage) },
                                      icons: { catalog in
                GameCatalog.contentFolder(gameDir: gameDir).map { ItemIconSheets.load(gameContent: $0, catalog: catalog) }
                    ?? ItemIconSheets(sheets: [:])
            }, mods: {
                guard let modsRoot else { return ContentPatcherObjects() }
                let language = GameCatalog.gameLanguage(appLanguage: appLanguage)
                return ContentPatcherObjects.cachedRead(mods: mods, modsRoot: modsRoot, language: language)
            })
        }
        .alert(confirmationTitle,
               isPresented: Binding(get: { confirmation != nil },
                                    set: { if !$0 { confirmation = nil; pendingSaveAction = nil } }),
               presenting: confirmation) { pending in
            switch pending {
            case .staleEdit:
                Button(localization.L(L10n.Saves.overwriteAnyway), role: .destructive) {
                    pendingSaveAction?()
                    pendingSaveAction = nil
                }
            case .discardChanges:
                Button(localization.L(L10n.Saves.discardChanges), role: .destructive) {
                    viewModel.navigationStore.setEditingSave(nil)
                }
            }
            Button(localization.L(L10n.Saves.cancel), role: .cancel) { pendingSaveAction = nil }
        } message: { pending in
            switch pending {
            case .staleEdit: Text(localization.L(L10n.Saves.confirmStaleEditMsg))
            case .discardChanges: Text(localization.L(L10n.Saves.discardChangesMsg))
            }
        }
    }

    private var confirmationTitle: String {
        switch confirmation {
        case .staleEdit: return localization.L(L10n.Saves.confirmStaleEdit)
        case .discardChanges: return localization.L(L10n.Saves.discardChangesTitle)
        case nil: return ""
        }
    }

    private func footer(_ session: SaveEditSession) -> some View {
        let count = session.changeCount
        return VStack(spacing: 0) {
            Divider()
            HStack(spacing: 12) {
                Text(localization.L(L10n.Saves.backupNote))
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .truncationMode(.tail)
                Spacer()
                Button(count == 0 ? localization.L(L10n.Saves.saveChanges)
                       : String(format: localization.L(L10n.Saves.saveChangesCount), count)) {
                    confirmedOrWarn { performSave(session, overwriteNewer: $0) }
                }
                .keyboardShortcut("s", modifiers: .command)
                .buttonStyle(.borderedProminent)
                .disabled(count == 0 || viewModel.isSaveOperationRunning)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .background(.bar)
        }
    }

    private func close(_ session: SaveEditSession) {
        if session.changeCount > 0 { confirmation = .discardChanges }
        else { viewModel.navigationStore.setEditingSave(nil) }
    }

    private func confirmedOrWarn(_ action: @escaping (_ overwriteNewer: Bool) -> Void) {
        if viewModel.isSaveStale(save) {
            pendingSaveAction = { action(true) }
            confirmation = .staleEdit
        } else {
            action(false)
        }
    }

    private func performSave(_ session: SaveEditSession, overwriteNewer: Bool) {
        viewModel.setNote(for: save.folderName, tag: session.noteTag, note: session.noteText)
        let edits = session.pendingEdits()
        guard edits.sheet != nil || edits.items != nil || edits.chests != nil else {
            return viewModel.navigationStore.setEditingSave(nil)
        }
        viewModel.saveEdits(info: save, sheet: edits.sheet, items: edits.items, chests: edits.chests,
                            expected: session.expectedStamp(overwriteNewer: overwriteNewer))
    }

    private var modsSegment: some View {
        Form {
            SavePausedFootprintSection(vm: viewModel, localization: localization, save: save, currentTab: $currentTab)
            SaveAbsentModsSection(vm: viewModel, localization: localization, save: save)
        }
        .formStyle(.grouped)
    }

    private func shown(_ segment: SaveSegment, _ current: SaveSegment,
                       @ViewBuilder content: () -> some View) -> some View {
        let visible = segment == current
        return content()
            .zIndex(visible ? 1 : 0)
            .opacity(visible ? 1 : 0)
            .allowsHitTesting(visible)
            .disabled(!visible)
            .accessibilityHidden(!visible)
    }

    private func label(_ segment: SaveSegment) -> String {
        switch segment {
        case .details: return localization.L(L10n.Saves.segmentDetails)
        case .chests:  return localization.L(L10n.Saves.segmentChests)
        case .mods:    return localization.L(L10n.Saves.segmentMods)
        case .history: return localization.L(L10n.Saves.timeline)
        }
    }
}
