import Foundation

/// Le parcours du dossier `Mods` (B6-D2) : un dossier qui porte un
/// `manifest.json` est un mod — on n'y descend plus, même manifeste cassé
/// (SMAPI non plus ne descend sous un mod) ; les autres dossiers (groupes,
/// packs imbriqués) se descendent jusqu'à 4 niveaux de chemin relatif.
/// Dossiers cachés énumérés aussi : un mod désactivé est un dossier pointé
/// (§4.1), lu après les actifs. Type pur : rien n'est écrit.
struct ModsFolderScanner {
    /// Profondeur maximale d'un pack sous `Mods` (niveau 1 = enfants).
    private static let maxDepth = 4
    /// Le framework dont un pack Content Patcher est l'hôte.
    private static let contentPatcher = "Pathoschild.ContentPatcher"

    private let language: String
    private var packs: [Pack] = []

    /// Un pack CP trouvé : chemin relatif pour l'ordre, dossier, `ModId`.
    private struct Pack {
        let path: String
        let folder: URL
        let modId: String
    }

    init(language: String) { self.language = language }

    /// Collecte les packs CP sous `folder` — absent ou illisible : rien,
    /// sans erreur. Énumération sans `skipsHiddenFiles` (§5.4).
    mutating func walk(_ folder: URL, prefix: [String] = [], depth: Int = 1) {
        var children: [String] = []
        do { children = try FileManager.default.contentsOfDirectory(atPath: folder.path) } catch { return }
        for name in children {
            let url = folder.appendingPathComponent(name)
            var isDirectory: ObjCBool = false
            guard FileManager.default.fileExists(atPath: url.path, isDirectory: &isDirectory),
                  isDirectory.boolValue else { continue }
            let relative = prefix + [name]
            let manifest = url.appendingPathComponent("manifest.json")
            if FileManager.default.fileExists(atPath: manifest.path) {
                // Mod : pas de descente. Lu seulement si pack CP complet —
                // sans `UniqueID`, SMAPI refuse le mod et ses patches ne
                // s'appliquent pas non plus en jeu.
                guard let json = PackFile.json(manifest),
                      let modId = Self.modId(of: json),
                      Self.hostsContentPatcher(json),
                      FileManager.default.fileExists(atPath: url.appendingPathComponent("content.json").path)
                else { continue }
                packs.append(Pack(path: relative.joined(separator: "/"), folder: url, modId: modId))
            } else if depth < Self.maxDepth {
                walk(url, prefix: relative, depth: depth + 1)
            }
        }
    }

    /// Lit les packs dans l'ordre prescrit — actifs, puis désactivés, à
    /// chemin relatif croissant — la première définition gagne.
    func read() -> ContentPatcherObjects {
        var result = ContentPatcherObjects()
        for pack in packs.sorted(by: Self.comesBefore) {
            result.absorb(ContentPatcherObjects.readPack(at: pack.folder, modId: pack.modId, language: language))
        }
        return result
    }

    /// Actifs avant désactivés ; à l'intérieur, chemin relatif croissant.
    private static func comesBefore(_ a: Pack, _ b: Pack) -> Bool {
        let aDisabled = a.path.split(separator: "/").contains { $0.hasPrefix(".") }
        let bDisabled = b.path.split(separator: "/").contains { $0.hasPrefix(".") }
        if aDisabled != bDisabled { return !aDisabled }
        return a.path < b.path
    }

    /// `ContentPackFor.UniqueID` vaut `Pathoschild.ContentPatcher` (sans casse).
    private static func hostsContentPatcher(_ manifest: [String: Any]) -> Bool {
        guard let host = ContentPatcherPacks.field(manifest, "ContentPackFor") as? [String: Any],
              let id = ContentPatcherPacks.field(host, "UniqueID") as? String else { return false }
        return id.trimmingCharacters(in: .whitespacesAndNewlines)
            .caseInsensitiveCompare(contentPatcher) == .orderedSame
    }

    /// L'identifiant de mod du pack — le jeton `{{ModId}}` de ses patches.
    private static func modId(of manifest: [String: Any]) -> String? {
        guard let id = ContentPatcherPacks.field(manifest, "UniqueID") as? String else { return nil }
        let trimmed = id.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }
}

/// B6-D2b — `scan` gardé en mémoire du processus : le dossier `Mods` ne se
/// relit que si son premier niveau change (noms des entrées, pointées
/// comprises — un mod désactivé est un dossier pointé, §4.1 — et leurs
/// dates de modification) ou si la langue diffère. Le balayage du parc réel
/// prend ~1 min : chaque partie ouverte ne doit plus le payer qu'une fois.
/// Sûr depuis n'importe quel fil (il court dans la tâche détachée de
/// `SaveEditSession.loadCatalog`) : tout passe par le verrou, le balayage
/// compris — deux appels simultanés du même dossier n'en font qu'un.
/// Sans fil imposé.
extension ContentPatcherObjects {
    static func cachedScan(modsFolder: URL, language: String) -> ContentPatcherObjects {
        modsScanMemory.value(modsFolder: modsFolder, language: language)
    }
}

/// La mémoire de `cachedScan` : une entrée par (dossier, langue) — des
/// dossiers distincts ne s'évincent pas, les tests parallèles à dossiers
/// distincts ne se voient pas. `@unchecked Sendable` : l'état vivant ne
/// sort jamais du verrou (AGENTS.md §4.6).
private final class ModsScanMemory: @unchecked Sendable {
    private struct Key: Hashable {
        let folder: String
        let language: String
    }

    /// Le résultat gardé et la signature du premier niveau qui l'a produit.
    private struct Kept {
        let signature: [String: Date]
        let value: ContentPatcherObjects
    }

    private let lock = NSLock()
    private var kept: [Key: Kept] = [:]

    func value(modsFolder: URL, language: String) -> ContentPatcherObjects {
        let key = Key(folder: modsFolder.resolvingSymlinksInPath().standardized.path, language: language)
        let signature = Self.signature(of: modsFolder)
        lock.lock()
        defer { lock.unlock() }
        if let entry = kept[key], entry.signature == signature { return entry.value }
        let value = ContentPatcherObjects.scan(modsFolder: modsFolder, language: language)
        kept[key] = Kept(signature: signature, value: value)
        return value
    }

    /// Noms des entrées de premier niveau de `Mods` et leur date de
    /// modification : renommer (toggle, §4.1), ajouter, retirer ou toucher
    /// une entrée force la relecture ; changer un fichier **dans** un pack ne
    /// touche pas le premier niveau — pas de relecture.
    private static func signature(of folder: URL) -> [String: Date] {
        let children: [URL]
        do {
            children = try FileManager.default.contentsOfDirectory(
                at: folder, includingPropertiesForKeys: [.contentModificationDateKey])
        } catch { return [:] }
        var result: [String: Date] = [:]
        for url in children { result[url.lastPathComponent] = modificationDate(of: url) }
        return result
    }

    /// La date de modification d'une entrée, `.distantPast` si elle échappe.
    private static func modificationDate(of url: URL) -> Date {
        do { return try url.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate ?? .distantPast }
        catch { return .distantPast }
    }
}

/// La mémoire du processus, posée une fois — `let` immuable, l'état vivant
/// est sous le verrou de la classe.
private let modsScanMemory = ModsScanMemory()
