import SwiftUI

/// A1-T10 — la feuille de confirmation du nettoyage : les clés candidates,
/// l'avertissement backup, et un bouton destructif distinct d'« Annuler »
/// (défaut). Les clés viennent du scan en cache, filtrées sur les uids que
/// la section affiche — la liste montrée est celle de la section ; la
/// suppression, elle, recalcule sur le fichier au moment du geste
/// (`SaveCleanupStore`).
struct SaveCleanupSheet: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject var localization: LocalizationStore
    let save: SaveGameInfo
    /// La date qui a servi au scan de la section — même clé de cache.
    let modified: Date
    let mods: [ModItem]
    /// Porte le verrou d'écriture des saves, partagé avec l'éditeur.
    let verrou: SavesStore
    let uids: Set<String>
    /// Relevé à l'ouverture — même garde que l'éditeur de la fiche.
    let gameRunning: Bool
    let onCleaned: () -> Void

    @State private var store = SaveCleanupStore()
    @State private var candidats: [String: [String]] = [:]

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text(localization.L(L10n.Saves.cleanupSheetTitle))
                    .font(.headline)
                    .lineLimit(1)
                    .accessibilityAddTraits(.isHeader)
                Spacer()
            }
            .padding(.horizontal, AppDesign.Spacing.xl)
            .padding(.vertical, AppDesign.Spacing.md)
            .background(.bar)
            Divider()

            Form {
                Section {
                    Text(localization.L(L10n.Saves.cleanupSheetIntro))
                        .font(.callout)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                    if gameRunning {
                        Label(localization.L(L10n.Saves.cleanupGameRunning),
                              systemImage: "exclamationmark.triangle.fill")
                            .font(.callout)
                            .foregroundStyle(AppDesign.Color.warning)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }

                if !candidats.isEmpty {
                    Section {
                        ForEach(candidats.keys.sorted(), id: \.self) { uid in
                            VStack(alignment: .leading, spacing: 2) {
                                Text(uid)
                                    .font(.callout.monospaced())
                                    .lineLimit(1)
                                    .truncationMode(.middle)
                                ForEach(candidats[uid] ?? [], id: \.self) { clé in
                                    Text(clé)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                        .lineLimit(1)
                                        .truncationMode(.middle)
                                }
                            }
                            .padding(.vertical, 2)
                        }
                    }
                }

                if case .terminé(let supprimées, let laissées) = store.phase {
                    Section {
                        Label(String(format: localization.L(L10n.Saves.cleanupDone), supprimées),
                              systemImage: "checkmark.circle.fill")
                            .foregroundStyle(AppDesign.Color.success)
                        if laissées > 0 {
                            Text(String(format: localization.L(L10n.Saves.cleanupKept), laissées))
                                .font(.callout)
                                .foregroundStyle(.secondary)
                        }
                    }
                } else if case .échec(let raison) = store.phase {
                    Section {
                        Label(texte(raison), systemImage: "exclamationmark.triangle.fill")
                            .foregroundStyle(AppDesign.Color.error)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
            .formStyle(.grouped)

            Divider()
            footer
                .padding(.horizontal, AppDesign.Spacing.xl)
                .padding(.vertical, AppDesign.Spacing.md)
                .background(.bar)
        }
        .frame(minWidth: 460, idealWidth: 520, minHeight: 340, idealHeight: 420)
        .task { await chargerCandidats() }
        .interactiveDismissDisabled(store.phase == .enCours)
        .onExitCommand { if store.phase != .enCours { dismiss() } }
    }

    @ViewBuilder
    private var footer: some View {
        switch store.phase {
        case .idle:
            HStack {
                Spacer()
                Button(localization.L(L10n.Saves.cancel), role: .cancel) { dismiss() }
                    .keyboardShortcut(.cancelAction)
                Button(localization.L(L10n.Saves.cleanupConfirm), role: .destructive) {
                    Task {
                        await store.nettoyer(save: save, mods: mods, verrou: verrou)
                        guard case .terminé(_, let laissées) = store.phase else { return }
                        onCleaned()
                        if laissées == 0 { dismiss() }
                    }
                }
                .buttonStyle(.borderedProminent)
                .tint(AppDesign.Color.error)
            }
        case .enCours:
            HStack(spacing: AppDesign.Spacing.sm) {
                ProgressView().controlSize(.small)
                Text(localization.L(L10n.Saves.cleanupWorking))
                    .font(.callout)
                    .foregroundStyle(.secondary)
                Spacer()
            }
        case .terminé, .échec:
            HStack {
                Spacer()
                Button(localization.L(L10n.Saves.cleanupClose)) { dismiss() }
                    .buttonStyle(.borderedProminent)
                    .keyboardShortcut(.defaultAction)
            }
        }
    }

    private func texte(_ raison: SaveCleanupStore.Raison) -> String {
        switch raison {
        case .backup: return localization.L(L10n.Saves.cleanupErrBackup)
        case .lecture: return localization.L(L10n.Saves.cleanupErrRead)
        case .écriture: return localization.L(L10n.Saves.cleanupErrWrite)
        case .aucuneClé: return localization.L(L10n.Saves.cleanupErrNone)
        case .occupé: return localization.L(L10n.Saves.cleanupErrBusy)
        case .refus(let clé): return localization.L(clé)
        }
    }

    /// Le scan est déjà en cache (la section vient de le lire) : pas de
    /// relecture des 37 Mo.
    private func chargerCandidats() async {
        guard let scan = await SaveFingerprintScanCache.scan(
            folderName: save.folderName, modified: modified, url: save.fileURL)
        else { return }
        let prefixe = "smapi/mod-data/"
        var par: [String: [String]] = [:]
        for clé in scan.modDataKeys.keys where clé.hasPrefix(prefixe) {
            let uid = clé.dropFirst(prefixe.count).prefix { $0 != "/" }.lowercased()
            if uids.contains(uid) { par[uid, default: []].append(clé) }
        }
        candidats = par.mapValues { $0.sorted() }
    }
}
