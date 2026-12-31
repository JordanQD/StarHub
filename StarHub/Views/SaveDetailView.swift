import SwiftUI

/// Read-only save detail pane: Mods footprint & missing-mods check, plus
/// Backup Timeline & restore.
struct SaveDetailView: View {
    var viewModel: StarHubTHViewModel
    @ObservedObject var localization: LocalizationStore
    let save: SaveGameInfo
    @Binding var currentTab: SidebarDestination
    @State private var backupRefreshToken = 0

    var body: some View {
        let navigation = viewModel.navigationStore
        Group {
            switch navigation.saveSegment {
            case .mods:
                modsSegment
            case .history:
                SaveTimelineView(vm: viewModel, localization: localization, save: save,
                                 refreshToken: backupRefreshToken)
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
    }

    private var modsSegment: some View {
        Form {
            SavePausedFootprintSection(vm: viewModel, localization: localization, save: save, currentTab: $currentTab)
            SaveAbsentModsSection(vm: viewModel, localization: localization, save: save)
        }
        .formStyle(.grouped)
    }

    private func label(_ segment: SaveSegment) -> String {
        switch segment {
        case .mods:    return localization.L(L10n.Saves.segmentMods)
        case .history: return localization.L(L10n.Saves.timeline)
        }
    }
}
