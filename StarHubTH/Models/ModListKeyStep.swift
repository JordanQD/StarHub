import Foundation

/// Où va la sélection de la liste des mods quand on presse une flèche (I-T6).
///
/// Pur, sans SwiftUI — testé dans Core. L'ordre reçu est le cadrage complet
/// que la liste vient de rendre (filtres, tri, recherche, sections
/// dépliées) : la liste est continue, la vue défile jusqu'au mod rendu.
///
/// Sans sélection (ou une sélection sortie du cadrage), ↓ prend le premier
/// mod et ↑ le dernier.
public enum ModListKeyStep {
    public enum Move: Sendable { case previous, next, first, last }

    /// `nil` quand rien ne bouge : liste vide, ou déjà au bout.
    public static func target(from current: String?, move: Move, in order: [String]) -> String? {
        guard !order.isEmpty else { return nil }
        switch (move, current.flatMap { order.firstIndex(of: $0) }) {
        case (.first, _): return order[0]
        case (.last, _): return order[order.count - 1]
        case (.next, let i?): return i + 1 < order.count ? order[i + 1] : nil
        case (.previous, let i?): return i > 0 ? order[i - 1] : nil
        case (.next, nil): return order[0]
        case (.previous, nil): return order[order.count - 1]
        }
    }
}
