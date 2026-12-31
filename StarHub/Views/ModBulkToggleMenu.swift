import SwiftUI

/// Actions sur la sélection, le cadrage courant et l’historique.
struct ModBulkToggleMenu: View {
    let scoped: [ModItem]
    let selected: [ModItem]
    var viewModel: StarHubTHViewModel
    @ObservedObject var localization: LocalizationStore
    @Binding var target: Bool?
    @State private var showsHistory = false
    @State private var disabledTargets: [String] = []
    @State private var confirmingClearDisabled = false
    @State private var archiveRequest: FolderArchiveRequest?

    var body: some View {
        let anyDisabled = scoped.contains { !$0.isEnabled }
        let anyEnabled = scoped.contains { $0.isEnabled }
        Menu {
            if !selected.isEmpty {
                Button {
                    viewModel.toggleMods(selected, enable: true)
                } label: {
                    Label(localization.L(L10n.Mods.selectionEnable), systemImage: "play.circle")
                }
                .disabled(!selected.contains { !$0.isEnabled })

                Button {
                    viewModel.toggleMods(selected, enable: false)
                } label: {
                    Label(localization.L(L10n.Mods.selectionPause), systemImage: "pause.circle")
                }
                .disabled(!selected.contains { $0.isEnabled })

                Divider()
            }

            Button {
                target = true
            } label: {
                Label(localization.L(L10n.Mods.enableAll), systemImage: "checkmark.circle")
            }
            .disabled(!anyDisabled)

            Button {
                target = false
            } label: {
                Label(localization.L(L10n.Mods.disableAll), systemImage: "xmark.circle")
            }
            .disabled(!anyEnabled)

            Divider()
            Button {
                showsHistory = true
            } label: {
                Label(localization.L(L10n.ActivationHistory.menuEntry), systemImage: "clock.arrow.circlepath")
            }

            Divider()
            Button {
                guard let request = FolderArchiveRequest.mods(from: viewModel, localization) else {
                    viewModel.showModal(message: localization.L(L10n.Settings.gameDirNotSet))
                    return
                }
                archiveRequest = request
            } label: {
                Label(localization.L(L10n.Settings.backupMods), systemImage: "archivebox")
            }

            Button(role: .destructive) {
                disabledTargets = viewModel.disabledModTargets()
                if disabledTargets.isEmpty {
                    viewModel.showModal(message: localization.L(L10n.VM.cleanModsNotFound))
                } else {
                    confirmingClearDisabled = true
                }
            } label: {
                Label(localization.L(L10n.Settings.clearDisabledMods), systemImage: "trash")
            }
        } label: {
            Label(localization.L(L10n.Mods.activationActions), systemImage: "power")
        }
        .help(localization.L(L10n.Mods.activationActions))
        .sheet(isPresented: $showsHistory) {
            ActivationHistorySheet(viewModel: viewModel, localization: localization, isPresented: $showsHistory)
        }
        .sheet(item: $archiveRequest) {
            FolderArchiveSheet(localization: localization, request: $0)
        }
        .alert(localization.L(L10n.Settings.clearDisabledMods), isPresented: $confirmingClearDisabled) {
            Button(localization.L(L10n.Settings.deleteJunkMods), role: .destructive) {
                viewModel.cleanDisabledMods(targets: disabledTargets)
            }
            Button(localization.L(L10n.Saves.cancel), role: .cancel) { }
        } message: {
            Text(String(format: localization.L(L10n.Settings.clearDisabledConfirmCount),
                        Int64(disabledTargets.count)))
        }
    }
}
