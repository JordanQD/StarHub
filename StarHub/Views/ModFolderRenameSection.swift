import SwiftUI

/// Renommer le dossier disputé par deux mods (X60).
///
/// **Ce que ça répare.** `ModItem.id` est le nom de dossier, et deux mods
/// peuvent porter le même — `X` actif et `.X` en pause sont deux dossiers
/// distincts. Ils se partagent alors tout ce que l'app indexe dessus, un
/// `ForEach` n'en rend qu'un, et un profil qui demande d'échanger leurs états
/// ne peut pas aboutir. Donner son propre nom à l'un des deux est le seul geste
/// qui supprime la cause.
///
/// La vue laisse **choisir lequel** renommer : les deux prétendants sont
/// nommés, avec leur auteur, leur identifiant et l'état de leur dossier. Sans
/// ça, l'utilisateur renommerait au hasard celui que la liste des mods lui
/// montre — c'est-à-dire, justement, celui qu'elle a choisi arbitrairement.
struct ModFolderRenameSection: View {
    var vm: StarHubViewModel
    @ObservedObject var localization: LocalizationStore
    let folderName: String
    let onDone: () -> Void

    @State private var selectedUniqueId: String?
    @State private var newName: String = ""
    @State private var failure: String?

    /// Les mods qui réclament ce nom logique. Deux en général ; la vue tient
    /// n'en trouver qu'un (le parc a bougé depuis l'ouverture de la feuille).
    private var claimants: [ModItem] {
        vm.scanStore.mods.filter { $0.folderName == folderName }
    }

    private var chosen: ModItem? {
        claimants.first { $0.uniqueId == selectedUniqueId } ?? claimants.first
    }

    private var verdict: ModFolderRename.Verdict {
        guard let chosen else { return .empty }
        return ModFolderRename.validate(newName, renaming: chosen.folderName,
                                        existing: vm.scanStore.mods.map(\.folderName))
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text(localization.L(L10n.Mods.renameTitle))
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
                    Text(localization.L(L10n.Mods.renameExplain))
                        .font(.callout)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                if !claimants.isEmpty {
                    Section {
                        ForEach(claimants, id: \.uniqueId) { mod in
                            Button {
                                selectedUniqueId = mod.uniqueId
                            } label: {
                                HStack(spacing: AppDesign.Spacing.sm) {
                                    Image(systemName: mod.uniqueId == chosen?.uniqueId
                                          ? "largecircle.fill.circle" : "circle")
                                        .foregroundStyle(mod.uniqueId == chosen?.uniqueId ? Color.accentColor : .secondary)
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text("\(mod.name) — \(mod.author)")
                                            .font(.body)
                                            .foregroundStyle(.primary)
                                        Text("\(mod.uniqueId) · \(mod.physicalFolderName)")
                                            .font(.footnote)
                                            .foregroundStyle(.secondary)
                                    }
                                    Spacer(minLength: 0)
                                }
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                if claimants.count > 1 || (vm.isGameRunning() && chosen?.isEnabled == true) {
                    Section {
                        if claimants.count > 1 {
                            note(localization.L(L10n.Mods.renameSharedNote), icon: "arrow.uturn.left")
                        }
                        if vm.isGameRunning(), chosen?.isEnabled == true {
                            note(localization.L(L10n.Mods.renameGameRunning), icon: "gamecontroller.fill")
                        }
                    }
                }

                Section {
                    TextField(localization.L(L10n.Mods.renameField), text: $newName)
                    if let message = message(for: verdict) {
                        Text(message)
                            .font(.footnote)
                            .foregroundStyle(AppDesign.Color.error)
                    }
                    if let failure {
                        Text(failure)
                            .font(.footnote)
                            .foregroundStyle(AppDesign.Color.error)
                    }
                }
            }
            .formStyle(.grouped)

            Divider()
            HStack {
                Spacer()
                Button(localization.L(L10n.Saves.cancel)) { onDone() }
                    .keyboardShortcut(.cancelAction)
                Button(localization.L(L10n.Mods.renameConfirm)) { rename() }
                    .buttonStyle(.borderedProminent)
                    .keyboardShortcut(.defaultAction)
                    .disabled(verdict != .ok)
            }
            .padding(.horizontal, AppDesign.Spacing.xl)
            .padding(.vertical, AppDesign.Spacing.md)
            .background(.bar)
        }
        .frame(minWidth: 520, idealWidth: 580, minHeight: 380, idealHeight: 460)
        .onAppear {
            selectedUniqueId = claimants.first?.uniqueId
            newName = folderName
        }
    }

    private func note(_ text: String, icon: String) -> some View {
        HStack(alignment: .top, spacing: AppDesign.Spacing.sm) {
            Image(systemName: icon)
                .foregroundStyle(AppDesign.Color.warning)
            Text(text)
                .font(.footnote)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
    }

    /// Rien tant que le champ n'a pas bougé : afficher « c'est déjà son nom »
    /// à l'ouverture reprocherait à l'utilisateur de n'avoir encore rien tapé.
    private func message(for verdict: ModFolderRename.Verdict) -> String? {
        switch verdict {
        case .ok, .unchanged: return nil
        case .empty: return localization.L(L10n.Mods.renameErrorEmpty)
        case .leadingDot: return localization.L(L10n.Mods.renameErrorDot)
        case .invalidCharacter: return localization.L(L10n.Mods.renameErrorCharacter)
        case .alreadyTaken: return localization.L(L10n.Mods.renameErrorTaken)
        }
    }

    private func rename() {
        guard let chosen else { return }
        switch vm.renameModFolder(chosen, to: newName) {
        case .renamed:
            onDone()
        case .refused(let verdict):
            failure = message(for: verdict)
        case .failed(let reason):
            failure = String(format: localization.L(L10n.Mods.renameFailed), reason)
        }
    }
}
