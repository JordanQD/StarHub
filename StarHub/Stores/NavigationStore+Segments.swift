import Foundation

// Les segments des pages à onglets, sortis de `NavigationStore.swift`
// (plafond de 400 lignes) pour y loger le canal d'aperçu de profil (N-12).

/// Données de la modale de notes de version (page Mises à jour).
struct ReleaseNotesModalItem: Identifiable, Equatable, Sendable {
    let id: String
    let title: String
    let version: String
    let notes: String
}

/// Les sous-onglets de Conflits & Raccourcis dans le Diagnostic.
enum AlertsSegment: CaseIterable, Sendable {
    case alerts, keybinds, conflicts
}

/// Les quatre segments de la page « Sauvegardes & Stockage ».
enum BackupsSegment: CaseIterable, Sendable {
    case install, config, files, storage
}

/// Les trois onglets plats du « Diagnostic » (Santé & Alertes · Conflits · Raccourcis).
enum DiagnosticsSegment: CaseIterable, Sendable {
    case health, conflicts, keybinds
}

/// R6 — les segments de la page d'une partie (mode lecteur + sauvegardes).
/// TODO(cleanup): SaveEditSession & SaveChest models retained pending Core cleanup.
enum SaveSegment: CaseIterable, Sendable {
    case mods, history
}

extension NavigationStore {
    /// Ouvre une partie sur un segment : « Modifier », « Historique… » ou
    /// « Mods de cette partie » du menu d'actions.
    func openSave(_ save: SaveGameInfo, segment: SaveSegment) {
        setEditingSave(save)
        saveSegment = segment
    }

    /// N-08 — ↩ sur une partie dans la palette : sa page, sur Détails.
    func requestSave(folderName: String) {
        pendingSaveFocus = folderName
        requestTab(.saves)
    }

    /// Consommé sur l'onglet des parties : par `MainView` à l'arrivée, après
    /// la remise à zéro du changement d'onglet (poser `editingSave` avant
    /// serait effacé), par `SavesTab` si l'on y est déjà. Une partie disparue
    /// n'ouvre rien ; la demande tombe dans tous les cas.
    func consumeSaveFocus(in saves: [SaveGameInfo]) {
        guard let folderName = pendingSaveFocus else { return }
        pendingSaveFocus = nil
        if let save = saves.first(where: { $0.folderName == folderName }) {
            openSave(save, segment: .mods)
        }
    }
}
