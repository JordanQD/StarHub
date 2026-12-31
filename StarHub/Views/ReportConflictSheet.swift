import SwiftUI

/// La feuille « Signaler un conflit » : sélecteur du mod visé (les autres
/// mods du parc, triés) et note libre. La cible revient vide à chaque
/// ouverture (patron des brouillons) — `MainView` remet aussi les deux
/// brouillons à l'ouverture du geste.
struct ReportConflictSheet: View {
    var vm: StarHubViewModel
    @ObservedObject var localization: LocalizationStore
    let modFolderName: String
    @Binding var target: String?
    @Binding var note: String
    let close: () -> Void

    private var candidates: [ModItem] {
        vm.scanStore.mods.flattenedMods
            .filter { $0.folderName != modFolderName }
            .alphabeticalListOrder
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text(localization.L(L10n.Conflicts.reportButton))
                    .font(.headline)
                    .accessibilityAddTraits(.isHeader)
                Spacer()
            }
            .padding(.horizontal, AppDesign.Spacing.xl)
            .padding(.vertical, AppDesign.Spacing.md)
            .background(.bar)
            Divider()

            Form {
                Section {
                    Picker(localization.L(L10n.Conflicts.pickMod), selection: $target) {
                        Text("—").tag(String?.none)
                        ForEach(candidates, id: \.folderName) { candidate in
                            Text(candidate.name).tag(String?.some(candidate.folderName))
                        }
                    }
                    TextField(localization.L(L10n.Conflicts.notePlaceholder), text: $note)
                }
            }
            .formStyle(.grouped)

            Divider()
            HStack {
                Spacer()
                Button(localization.L(L10n.Saves.cancel)) { close() }
                    .keyboardShortcut(.cancelAction)
                Button(localization.L(L10n.Conflicts.reportConfirm)) {
                    if let targetFolder = target {
                        vm.declareConflict(ModConflictPair(modFolderName, targetFolder), note: note)
                    }
                    close()
                }
                .buttonStyle(.borderedProminent)
                .keyboardShortcut(.defaultAction)
                .disabled(target == nil)
            }
            .padding(.horizontal, AppDesign.Spacing.xl)
            .padding(.vertical, AppDesign.Spacing.md)
            .background(.bar)
        }
        .frame(width: 440, height: 260)
    }
}
