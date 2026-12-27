import Foundation

/// **Temporaire** — mesure de la pagination de la liste des mods
/// (2026-12-27, suite de l'audit du fork JordanQD/StarHub, issue #9).
///
/// Réglage caché, sans interface : l'auteur le pose au terminal, relance
/// l'app et compare les trois rendus sur son parc.
///
///     defaults write com.mrbabilo.StarHubFR debugModListMeasureMode -int 2
///     defaults delete com.mrbabilo.StarHubFR debugModListMeasureMode
///
/// - `0` (ou absent, ou inconnu) : liste paginée, le comportement livré ;
/// - `1` : tous les mods sur une page, lignes construites d'un coup (`VStack`) ;
/// - `2` : tous les mods sur une page, lignes paresseuses (`LazyVStack`).
///
/// À retirer avec sa clé `UDKey.debugModListMeasureMode` une fois la
/// pagination tranchée (`docs/agents/ui.md`).
public enum ModListMeasureMode: Int, Sendable {
    case paged = 0
    case continuousEager = 1
    case continuousLazy = 2

    /// Taille de page des modes continus : assez grande pour tout parc
    /// réel, assez petite pour que `(page - 1) * pageSize` ne déborde jamais.
    static let continuousPageSize = 1_000_000

    public static func current(_ defaults: UserDefaults = .standard) -> ModListMeasureMode {
        ModListMeasureMode(rawValue: defaults.integer(forKey: UDKey.debugModListMeasureMode)) ?? .paged
    }

    public func pageSize(paged: Int) -> Int {
        self == .paged ? paged : Self.continuousPageSize
    }

    /// Lignes de la liste en `LazyVStack` plutôt qu'en `VStack`.
    public var lazyRows: Bool { self == .continuousLazy }
}
