import Foundation

/// B6-D2b (suites 2) — `cachedRead` gardé en mémoire du processus : le parc
/// réel prend ~1 min à lire, chaque partie ouverte ne doit plus le payer
/// qu'une fois. Une **seule** entrée, la dernière lecture — la mémoire
/// reste bornée ; changer de langue ou de parc relit, c'est voulu :
/// l'entrée d'avant ne vaut plus rien pour la nouvelle demande.
/// Sûr depuis n'importe quel fil (il court dans la tâche détachée de
/// `SaveEditSession.loadCatalog`) : signature, lecture et pose passent par
/// le verrou — deux appels simultanés de la même liste n'en font qu'un.
/// Sans fil imposé.
extension ContentPatcherObjects {
    static func cachedRead(mods: [ModItem], modsRoot: String, language: String) -> ContentPatcherObjects {
        modObjectsMemory.value(mods: mods, modsRoot: modsRoot, language: language)
    }
}

/// La mémoire de `cachedRead`. `@unchecked Sendable` : l'état vivant ne
/// sort jamais du verrou (AGENTS.md §4.6).
private final class ModObjectsMemory: @unchecked Sendable {
    /// Un pack relevé pour la signature : son `folderName` logique, l'état
    /// de sa racine — le toggle (§4.1) renomme le dossier physique sans
    /// toucher au `content.json`, seul l'état de la racine bouge — et la
    /// date de modification de son `content.json`, qu'une mise à jour de
    /// mod réécrit. Le reste du pack (inclusions, PNG, i18n) ne compte
    /// pas : le `content.json` est la porte de tout ce qui se lit.
    private struct Stamp: Equatable {
        let folderName: String
        let rootEnabled: Bool
        let contentModified: Date
    }

    /// La langue de la lecture et les packs relevés, dans l'ordre de `read`.
    private struct Signature: Equatable {
        let language: String
        let stamps: [Stamp]
    }

    private let lock = NSLock()
    /// La dernière lecture — `nil` tant que rien n'a été lu.
    private var kept: (signature: Signature, value: ContentPatcherObjects)?

    func value(mods: [ModItem], modsRoot: String, language: String) -> ContentPatcherObjects {
        // Liste vide (scan de l'app pas encore fini, dossier `Mods`
        // illisible) : rien à lire — et rien à garder, la mémoire ne se
        // fige pas sur ce vide (revue B6-D suites 2).
        guard !mods.isEmpty else { return ContentPatcherObjects() }
        lock.lock()
        defer { lock.unlock() }
        // La signature se relève sous le verrou : celle d'une lecture
        // concurrente ne peut pas se glisser entre le relevé et la
        // comparaison (revue S2 — l'ancienne mémoire la calculait dehors).
        let signature = Self.signature(mods: mods, modsRoot: modsRoot, language: language)
        if let kept, kept.signature == signature { return kept.value }
        let value = ContentPatcherObjects.read(mods: mods, modsRoot: modsRoot, language: language)
        kept = (signature: signature, value: value)
        return value
    }

    /// La signature d'une demande : la langue, et pour chaque pack de la
    /// liste — même ordre que `read` — son `folderName`, l'état de sa
    /// racine et la date de modification de son `content.json`.
    private static func signature(mods: [ModItem], modsRoot: String, language: String) -> Signature {
        var stamps: [Stamp] = []
        for root in ContentPatcherObjects.packRoots(mods) {
            for dir in ContentPatcherPacks.packDirectories(of: root, modsRoot: modsRoot) {
                stamps.append(Stamp(folderName: dir.folderName,
                                    rootEnabled: root.isEnabled,
                                    contentModified: modified(of: dir.path + "/content.json")))
            }
        }
        return Signature(language: language, stamps: stamps)
    }

    /// La date de modification d'un fichier, `.distantPast` si elle échappe.
    private static func modified(of path: String) -> Date {
        do {
            return try FileManager.default.attributesOfItem(atPath: path)[.modificationDate] as? Date ?? .distantPast
        } catch { return .distantPast }
    }
}

/// La mémoire du processus, posée une fois — `let` immuable, l'état vivant
/// est sous le verrou de la classe.
private let modObjectsMemory = ModObjectsMemory()
