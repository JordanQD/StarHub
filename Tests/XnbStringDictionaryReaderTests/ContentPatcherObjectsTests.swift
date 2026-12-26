import Foundation
import Testing
@testable import StarHubTHCore

/// La lecture d'un pack Content Patcher (B6-D1) : `EditData` des deux tables
/// d'objets, `Load` de PNG, `Include`, jetons simples — et le balayage du
/// dossier `Mods` qui les rassemble (B6-D2). Packs fabriqués dans un dossier
/// jetable — aucun jeu ni mod du parc dans le dépôt ; les PNG y sont des
/// octets quelconques (leur décodage est B6-D3) ; le parc réel seulement
/// derrière `STARDEW_MODS_DIR`.
struct ContentPatcherObjectsTests {
    /// Un dossier jetable avec le pack dedans (`content.json` à sa racine) ;
    /// `writeOutside` pose des fichiers **à côté** du pack pour prouver
    /// qu'on ne les lit jamais. Les écritures jettent (revue B6-D) : une
    /// fixture mal posée fait échouer le test au lieu de le laisser tourner
    /// à vide sur un dossier absent.
    private struct PackFixture {
        let home: URL
        let pack: URL
        init() throws {
            home = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
            pack = home.appendingPathComponent("[CP] Pack")
            try FileManager.default.createDirectory(at: pack, withIntermediateDirectories: true)
        }
        @discardableResult
        func write(_ relative: String, _ text: String) throws -> URL { try write(in: pack, relative, text) }
        @discardableResult
        func writeOutside(_ relative: String, _ text: String) throws -> URL { try write(in: home, relative, text) }
        private func write(in base: URL, _ relative: String, _ text: String) throws -> URL {
            let url = base.appendingPathComponent(relative)
            try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            try text.write(to: url, atomically: true, encoding: .utf8)
            return url
        }
        func read(modId: String, language: String = "fr") -> ContentPatcherObjects {
            ContentPatcherObjects.readPack(at: pack, modId: modId, language: language)
        }
        func remove() { try? FileManager.default.removeItem(at: home) }
    }

    /// Le PNG stocké est l'emplacement résolu du fichier : même normalisation
    /// pour l'attendu (`/var` est un symlink sur macOS, §4.9).
    private static func location(_ url: URL) -> URL {
        url.resolvingSymlinksInPath().standardized
    }

    /// Le dossier `Mods` d'un jeu, fabriqué dans un dossier jetable : mods C#,
    /// groupes, packs actifs ou désactivés — le balayage de B6-D2 s'y exerce.
    /// Même règle d'écriture que `PackFixture` : jeter, pas avaler.
    private struct ModsFixture {
        let mods: URL
        init() throws {
            mods = FileManager.default.temporaryDirectory
                .appendingPathComponent(UUID().uuidString).appendingPathComponent("Mods")
            try FileManager.default.createDirectory(at: mods, withIntermediateDirectories: true)
        }
        @discardableResult
        func write(_ relative: String, _ text: String) throws -> URL {
            let url = mods.appendingPathComponent(relative)
            try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            try text.write(to: url, atomically: true, encoding: .utf8)
            return url
        }
        /// Un pack CP minimal : `manifest.json` pour Content Patcher, un
        /// `content.json` qui définit un objet de `SpriteIndex` donné.
        @discardableResult
        func writePack(_ folder: String, uniqueID: String, id: String, spriteIndex: Int) throws -> URL {
            try write("\(folder)/manifest.json", """
            {
                "Name": "\(folder)",
                "UniqueID": "\(uniqueID)",
                "ContentPackFor": { "UniqueID": "Pathoschild.ContentPatcher" }
            }
            """)
            return try write("\(folder)/content.json", """
            {
                "Changes": [
                    {
                        "Action": "EditData",
                        "Target": "Data/Objects",
                        "Entries": { "\(id)": { "Name": "\(id)", "SpriteIndex": \(spriteIndex) } }
                    }
                ]
            }
            """)
        }
        func scan(language: String = "fr") -> ContentPatcherObjects {
            ContentPatcherObjects.scan(modsFolder: mods, language: language)
        }
        func remove() {
            try? FileManager.default.removeItem(at: mods.deletingLastPathComponent())
        }
    }

    @Test func anEditDataEntryWithItsLoadedPng() throws {
        let f = try PackFixture()
        defer { f.remove() }
        try f.write("content.json", #"""
        {
            "Format": "2.9.0",
            "Changes": [
                {
                    "Action": "Load",
                    "Target": "Mods/{{ModId}}/Objects",
                    "FromFile": "assets/objects.png"
                },
                {
                    "Action": "EditData",
                    "Target": "Data/Objects",
                    "Entries": {
                        "{{ModId}}_Fig": {
                            "Name": "Fig",
                            "DisplayName": "Fig",
                            "Texture": "Mods\\{{ModId}}\\Objects",
                            "SpriteIndex": 3
                        }
                    }
                }
            ]
        }
        """#)
        let png = try f.write("assets/objects.png", "png")
        let result = f.read(modId: "Author.Mod")
        guard let fig = result.objects["Author.Mod_Fig"] else {
            Issue.record("entrée Author.Mod_Fig manquante")
            return
        }
        // Le jeu écrit `Mods\Author.Mod\Objects` : l'entrée porte l'asset en `/`.
        #expect(fig.texture == "Mods/Author.Mod/Objects")
        #expect(fig.spriteIndex == 3)
        #expect(fig.displayName == "Fig")
        #expect(result.textures[ContentPatcherObjects.assetKey("Mods/Author.Mod/Objects")] == Self.location(png))
    }

    @Test func targetTokensInFromFile() throws {
        let f = try PackFixture()
        defer { f.remove() }
        try f.write("content.json", #"""
        {
            "Changes": [
                {
                    "Action": "Load",
                    "Target": "Mods/A/Fig, Mods/A/Plum",
                    "FromFile": "assets/{{TargetWithoutPath}}.png"
                }
            ]
        }
        """#)
        let fig = try f.write("assets/Fig.png", "png")
        let plum = try f.write("assets/Plum.png", "png")
        let result = f.read(modId: "A")
        #expect(result.textures.count == 2)
        #expect(result.textures[ContentPatcherObjects.assetKey("Mods/A/Fig")] == Self.location(fig))
        #expect(result.textures[ContentPatcherObjects.assetKey("Mods/A/Plum")] == Self.location(plum))
    }

    @Test func configTokensUseDefaultThenConfigJson() throws {
        let f = try PackFixture()
        defer { f.remove() }
        try f.write("content.json", #"""
        {
            "ConfigSchema": {
                "Style": { "AllowValues": "Red, Blue", "Default": "Red, Blue" }
            },
            "Changes": [
                {
                    "Action": "EditData",
                    "Target": "Data/Objects",
                    "Entries": {
                        "A_Fig": { "Name": "Fig", "Texture": "Mods/A/{{Style}}", "SpriteIndex": 0 }
                    }
                }
            ]
        }
        """#)
        // Default "Red, Blue" : le premier élément de la liste.
        #expect(f.read(modId: "A").objects["A_Fig"]?.texture == "Mods/A/Red")
        // config.json du joueur l'emporte sur le défaut du schéma.
        try f.write("config.json", #"{"Style": "Blue"}"#)
        #expect(f.read(modId: "A").objects["A_Fig"]?.texture == "Mods/A/Blue")
    }

    @Test func anIncludedFileIsRead() throws {
        let f = try PackFixture()
        defer { f.remove() }
        try f.write("content.json", #"""
        {
            "Changes": [
                { "Action": "Include", "FromFile": "patches/objects.json, patches/more.json" }
            ]
        }
        """#)
        try f.write("patches/objects.json", #"""
        {
            "Changes": [
                {
                    "Action": "EditData",
                    "Target": "Data/Objects",
                    "Entries": { "A_Plum": { "Name": "Plum", "SpriteIndex": 1 } }
                }
            ]
        }
        """#)
        try f.write("patches/more.json", #"{"Changes": [{"Action": "EditData", "Target": "Data/Objects", "Entries": {"A_Nut": {"Name": "Nut", "SpriteIndex": 2}}}]}"#)
        let result = f.read(modId: "A")
        #expect(result.objects["A_Plum"]?.spriteIndex == 1)
        #expect(result.objects["A_Nut"]?.spriteIndex == 2)
    }

    @Test func anUnresolvedTokenDropsTheEntry() throws {
        let f = try PackFixture()
        defer { f.remove() }
        try f.write("content.json", #"""
        {
            "Changes": [
                {
                    "Action": "EditData",
                    "Target": "Data/Objects",
                    "Entries": {
                        "{{Season}}_Fig": { "Name": "Fig", "SpriteIndex": 0 },
                        "A_Berry": { "Name": "Berry", "Texture": "Mods/A/{{Season}}", "SpriteIndex": 1 }
                    }
                }
            ]
        }
        """#)
        let result = f.read(modId: "A")
        #expect(result.objects["{{Season}}_Fig"] == nil)
        #expect(result.objects["A_Berry"] == nil)
    }

    /// Revue B6-D — une entrée `{}` (objet vide, pas `null`) reste une entrée
    /// de repli, comme au jeu : nom = identifiant, planche par défaut, case 0.
    @Test func anEmptyEntryStillCounts() throws {
        let f = try PackFixture()
        defer { f.remove() }
        try f.write("content.json", #"""
        {
            "Changes": [
                {
                    "Action": "EditData",
                    "Target": "Data/Objects",
                    "Entries": { "A_Fig": {} }
                }
            ]
        }
        """#)
        let result = f.read(modId: "A")
        guard let fig = result.objects["A_Fig"] else {
            Issue.record("entrée A_Fig manquante — un objet vide reste une entrée")
            return
        }
        #expect(fig.displayName == "A_Fig")
        #expect(fig.texture == nil)
        #expect(fig.spriteIndex == 0)
    }

    /// Revue B6-D — comme Content Patcher, la **dernière** définition gagne
    /// dans un même pack : deux `EditData` successifs, deux `Load` du même
    /// asset, l'`Include` lu avant les `Changes` du `content.json` compte
    /// comme définition la plus ancienne. Entre packs, `absorb` garde
    /// « première gagne » (`absorbKeepsTheFirst`).
    @Test func theLastPatchWinsInsideAPack() throws {
        let f = try PackFixture()
        defer { f.remove() }
        try f.write("content.json", #"""
        {
            "Changes": [
                { "Action": "Include", "FromFile": "patches/first.json" },
                {
                    "Action": "EditData",
                    "Target": "Data/Objects",
                    "Entries": { "A_Fig": { "Name": "Fig", "Texture": "Mods/A/Objects", "SpriteIndex": 1 } }
                },
                {
                    "Action": "EditData",
                    "Target": "Data/Objects",
                    "Entries": { "A_Fig": { "Name": "Fig", "Texture": "Mods/A/Objects", "SpriteIndex": 7 } }
                },
                { "Action": "Load", "Target": "Mods/A/Objects", "FromFile": "assets/first.png" },
                { "Action": "Load", "Target": "Mods/A/Objects", "FromFile": "assets/last.png" }
            ]
        }
        """#)
        try f.write("patches/first.json", #"{"Changes": [{"Action": "EditData", "Target": "Data/Objects", "Entries": {"A_Fig": {"Name": "Fig", "SpriteIndex": 0}}}]}"#)
        let first = try f.write("assets/first.png", "a")
        let last = try f.write("assets/last.png", "b")
        let result = f.read(modId: "A")
        #expect(result.objects["A_Fig"]?.spriteIndex == 7)
        #expect(result.textures[ContentPatcherObjects.assetKey("Mods/A/Objects")] == Self.location(last))
        #expect(result.textures[ContentPatcherObjects.assetKey("Mods/A/Objects")] != Self.location(first))
    }

    /// Revue B6-D — un nombre de config reste un nombre (`1` → `"1"`, pas
    /// `"true"`), un booléen JSON rend `"true"`/`"false"` : le pont
    /// `NSNumber` → `Bool` confond les deux, seul le type CF départage.
    @Test func aNumericConfigValueStaysANumber() throws {
        let f = try PackFixture()
        defer { f.remove() }
        try f.write("content.json", #"""
        {
            "Changes": [
                {
                    "Action": "EditData",
                    "Target": "Data/Objects",
                    "Entries": { "A_Fig": { "Name": "Fig", "Texture": "Mods/A/{{Style}}", "SpriteIndex": 0 } }
                }
            ]
        }
        """#)
        try f.write("config.json", #"{"Style": 1}"#)
        #expect(f.read(modId: "A").objects["A_Fig"]?.texture == "Mods/A/1")
        try f.write("config.json", #"{"Style": true}"#)
        #expect(f.read(modId: "A").objects["A_Fig"]?.texture == "Mods/A/true")
    }

    /// Revue B6-D — un BOM UTF-8 en tête d'un JSON du pack (certains
    /// éditeurs Windows en posent) ne vide pas le pack : la marque se
    /// retire dans `PackFile.json`, avant `ManifestJSON.decode`.
    @Test func aBomDoesNotEmptyThePack() throws {
        let f = try PackFixture()
        defer { f.remove() }
        let json = #"{"Changes": [{"Action": "EditData", "Target": "Data/Objects", "Entries": {"A_Fig": {"Name": "Fig", "SpriteIndex": 0}}}]}"#
        try (Data([0xEF, 0xBB, 0xBF]) + Data(json.utf8))
            .write(to: f.pack.appendingPathComponent("content.json"))
        #expect(f.read(modId: "A").objects["A_Fig"]?.spriteIndex == 0)
    }

    @Test func aBannerCommentDoesNotSwallowThePack() throws {
        let f = try PackFixture()
        defer { f.remove() }
        // La bannière `//****` de SVE : une regex de bloc y verrait une
        // ouverture `/*` et mangerait le fichier (mesure D0).
        try f.write("content.json", """
        //**************************
        // [CP] Pack
        {
            "ConfigSchema": {
                "Style": { "Default": "Red" }
            },
            "Changes": [
                {
                    "Action": "EditData",
                    "Target": "Data/Objects",
                    "Entries": { "A_Fig": { "Name": "Fig", "Texture": "Mods/A/{{Style}}", "SpriteIndex": 0 } }
                }
            ]
        }
        """)
        #expect(f.read(modId: "A").objects["A_Fig"]?.texture == "Mods/A/Red")
    }

    @Test func aPathOutsideThePackIsIgnored() throws {
        let f = try PackFixture()
        defer { f.remove() }
        try f.write("content.json", #"""
        {
            "Changes": [
                { "Action": "Include", "FromFile": "../other/content.json" },
                { "Action": "Load", "Target": "Mods/A/X", "FromFile": "../x.png" }
            ]
        }
        """#)
        // Les deux fichiers existent, hors du pack : jamais lus.
        try f.writeOutside("other/content.json", #"{"Changes": [{"Action": "EditData", "Target": "Data/Objects", "Entries": {"A_Sneaky": {"Name": "Sneaky", "SpriteIndex": 0}}}]}"#)
        try f.writeOutside("x.png", "png")
        let result = f.read(modId: "A")
        #expect(result.objects.isEmpty)
        #expect(result.bigCraftables.isEmpty)
        #expect(result.textures.isEmpty)
    }

    @Test func displayNameFromI18n() throws {
        let content = #"""
        {
            "Changes": [
                {
                    "Action": "EditData",
                    "Target": "Data/Objects",
                    "Entries": { "A_Fig": { "Name": "Fig", "DisplayName": "{{i18n:fig.name}}", "SpriteIndex": 0 } }
                }
            ]
        }
        """#
        do {
            let f = try PackFixture(); defer { f.remove() }
            try f.write("content.json", content)
            try f.write("i18n/fr.json", #"{"fig.name": "Figue"}"#)
            #expect(f.read(modId: "A").objects["A_Fig"]?.displayName == "Figue")
        }
        do { // sans fr.json : default.json
            let f = try PackFixture(); defer { f.remove() }
            try f.write("content.json", content)
            try f.write("i18n/default.json", #"{"fig.name": "Fig default"}"#)
            #expect(f.read(modId: "A").objects["A_Fig"]?.displayName == "Fig default")
        }
        do { // sans i18n : Name
            let f = try PackFixture(); defer { f.remove() }
            try f.write("content.json", content)
            #expect(f.read(modId: "A").objects["A_Fig"]?.displayName == "Fig")
        }
    }

    @Test func bigCraftablesHaveTheirCategory() throws {
        let f = try PackFixture()
        defer { f.remove() }
        try f.write("content.json", #"""
        {
            "Changes": [
                {
                    "Action": "EditData",
                    "Target": "Data/BigCraftables",
                    "Entries": { "A_Chest": { "Name": "Chest", "Texture": "Mods/A/BC", "SpriteIndex": 5 } }
                },
                {
                    "Action": "EditData",
                    "Target": "Data/Objects",
                    "Entries": { "A_Fig": { "Name": "Fig", "Category": -8, "SpriteIndex": 0 } }
                }
            ]
        }
        """#)
        let result = f.read(modId: "A")
        #expect(result.bigCraftables["A_Chest"]?.category == GameCatalog.bigCraftableCategory)
        #expect(result.bigCraftables["A_Chest"]?.spriteIndex == 5)
        #expect(result.objects["A_Chest"] == nil) // un gros objet n'est pas un objet
        #expect(result.objects["A_Fig"]?.category == -8)
    }

    @Test func absorbKeepsTheFirst() throws {
        let first = try PackFixture()
        let second = try PackFixture()
        defer { first.remove() }
        defer { second.remove() }
        try first.write("content.json", #"""
        {
            "Changes": [
                { "Action": "Load", "Target": "Mods/A/Objects", "FromFile": "assets/sheet.png" },
                {
                    "Action": "EditData",
                    "Target": "Data/Objects",
                    "Entries": { "A_Fig": { "Name": "Fig", "Texture": "Mods/A/Objects", "SpriteIndex": 1 } }
                }
            ]
        }
        """#)
        let a = try first.write("assets/sheet.png", "a")
        try second.write("content.json", #"""
        {
            "Changes": [
                { "Action": "Load", "Target": "Mods/A/Objects", "FromFile": "assets/sheet.png" },
                {
                    "Action": "EditData",
                    "Target": "Data/Objects",
                    "Entries": {
                        "A_Fig": { "Name": "Fig", "Texture": "Mods/A/Objects", "SpriteIndex": 2 },
                        "B_Plum": { "Name": "Plum", "Texture": "Mods/A/Objects", "SpriteIndex": 7 }
                    }
                }
            ]
        }
        """#)
        try second.write("assets/sheet.png", "b")
        var result = first.read(modId: "A")
        result.absorb(second.read(modId: "A"))
        // Seule la clé absente entre : A_Fig et la texture du premier restent.
        #expect(result.objects["A_Fig"]?.spriteIndex == 1)
        #expect(result.objects["B_Plum"]?.spriteIndex == 7)
        #expect(result.textures[ContentPatcherObjects.assetKey("Mods/A/Objects")] == Self.location(a))
    }

    /// Le plan D1 : clés de `Changes` et de leurs champs sans casse (mesuré
    /// sur le parc : 193 `action` minuscules).
    @Test func actionAndFieldKeysAreCaseInsensitive() throws {
        let f = try PackFixture()
        defer { f.remove() }
        try f.write("content.json", #"""
        {
            "changes": [
                {
                    "action": "editdata",
                    "target": "Data/Objects",
                    "entries": { "A_Fig": { "name": "Fig", "texture": "Mods/A/T", "spriteindex": 4 } }
                }
            ]
        }
        """#)
        let result = f.read(modId: "A")
        #expect(result.objects["A_Fig"]?.texture == "Mods/A/T")
        #expect(result.objects["A_Fig"]?.spriteIndex == 4)
    }

    // MARK: - Balayage du dossier Mods (B6-D2)

    @Test func scanReadsOnlyContentPacks() throws {
        let f = try ModsFixture()
        defer { f.remove() }
        try f.write("README.txt", "pas un dossier")
        // Mod C# : pas un pack CP, et on n'y descend pas — le pack caché
        // dedans ne se lit pas (SMAPI non plus ne descend pas sous un mod).
        try f.write("CSharpMod/manifest.json", #"{"Name": "CSharp", "UniqueID": "Author.CSharp", "EntryDll": "CSharp.dll"}"#)
        try f.writePack("CSharpMod/[CP] Hidden", uniqueID: "Author.Hidden", id: "H_Sneaky", spriteIndex: 0)
        // Pack d'un autre framework (Json Assets) : ignoré.
        try f.write("[JA] Beta/manifest.json", #"{"Name": "Beta", "UniqueID": "Author.Beta", "ContentPackFor": {"UniqueID": "spacechase0.JsonAssets"}}"#)
        try f.write("[JA] Beta/content.json", #"{"Changes": [{"Action": "EditData", "Target": "Data/Objects", "Entries": {"B_Plum": {"Name": "Plum", "SpriteIndex": 0}}}]}"#)
        // ContentPackFor sans content.json : pas un pack.
        try f.write("[CP] Gamma/manifest.json", #"{"Name": "Gamma", "UniqueID": "Author.Gamma", "ContentPackFor": {"UniqueID": "Pathoschild.ContentPatcher"}}"#)
        try f.writePack("[CP] Alpha", uniqueID: "Author.Alpha", id: "A_Fig", spriteIndex: 0)
        let result = f.scan()
        #expect(result.objects["A_Fig"]?.spriteIndex == 0)
        #expect(result.objects["H_Sneaky"] == nil)
        #expect(result.objects["B_Plum"] == nil)
    }

    @Test func scanFindsNestedAndDisabledPacks() throws {
        let f = try ModsFixture()
        defer { f.remove() }
        // Groupe désactivé (dossier pointé, §4.1) : lu aussi — une partie
        // garde les objets d'un mod désactivé.
        try f.writePack(".Groupe/[CP] X", uniqueID: "Author.X", id: "X_Fig", spriteIndex: 2)
        // Pack imbriqué dans des dossiers sans manifeste (groupe, 3 niveaux).
        try f.writePack("Group/Inner/[CP] Y", uniqueID: "Author.Y", id: "Y_Plum", spriteIndex: 3)
        let result = f.scan()
        #expect(result.objects["X_Fig"]?.spriteIndex == 2)
        #expect(result.objects["Y_Plum"]?.spriteIndex == 3)
    }

    @Test func theEnabledCopyWins() throws {
        let f = try ModsFixture()
        defer { f.remove() }
        // Le désactivé `. [CP] X old` précède l'actif à l'ordre lexicographique :
        // l'ordre actifs-puis-désactivés doit l'emporter sur le tri.
        try f.writePack("[CP] X", uniqueID: "Author.X", id: "A_Fig", spriteIndex: 1)
        try f.writePack(".[CP] X old", uniqueID: "Author.X", id: "A_Fig", spriteIndex: 2)
        let result = f.scan()
        #expect(result.objects["A_Fig"]?.spriteIndex == 1)
    }

    /// B6-D2b — un second `cachedScan` du même dossier ne relit pas : le
    /// fichier changé **dans** le pack (imbriqué sous un groupe, le premier
    /// niveau de `Mods` ne bouge pas) reste invisible — le résultat gardé
    /// revient, preuve qu'on n'a pas rebalayé.
    @Test func cachedScanReusesAnUnchangedFolder() throws {
        let f = try ModsFixture()
        defer { f.remove() }
        try f.writePack("Group/[CP] X", uniqueID: "Author.X", id: "X_Fig", spriteIndex: 1)
        let first = ContentPatcherObjects.cachedScan(modsFolder: f.mods, language: "fr")
        #expect(first.objects["X_Fig"]?.spriteIndex == 1)
        try f.writePack("Group/[CP] X", uniqueID: "Author.X", id: "X_Fig", spriteIndex: 9)
        let second = ContentPatcherObjects.cachedScan(modsFolder: f.mods, language: "fr")
        #expect(second.objects["X_Fig"]?.spriteIndex == 1)  // gardé, pas relu
    }

    /// B6-D2b — le toggle d'un mod (préfixe point, §4.1) change le premier
    /// niveau : le dossier est relu. Le contenu du pack change en même
    /// temps — le toggle seul serait indistinguable (la copie désactivée se
    /// lit aussi) ; c'est le contenu neuf qui prouve la relecture.
    @Test func cachedScanRereadsAfterAToggle() throws {
        let f = try ModsFixture()
        defer { f.remove() }
        try f.writePack("[CP] X", uniqueID: "Author.X", id: "X_Fig", spriteIndex: 1)
        #expect(ContentPatcherObjects.cachedScan(modsFolder: f.mods, language: "fr").objects["X_Fig"]?.spriteIndex == 1)
        try FileManager.default.moveItem(at: f.mods.appendingPathComponent("[CP] X"),
                                         to: f.mods.appendingPathComponent(".[CP] X"))
        try f.writePack(".[CP] X", uniqueID: "Author.X", id: "X_Fig", spriteIndex: 9)
        #expect(ContentPatcherObjects.cachedScan(modsFolder: f.mods, language: "fr").objects["X_Fig"]?.spriteIndex == 9)
    }

    @Test func aMissingModsFolderIsEmpty() {
        let nowhere = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let result = ContentPatcherObjects.scan(modsFolder: nowhere, language: "fr")
        #expect(result.objects.isEmpty)
        #expect(result.bigCraftables.isEmpty)
        #expect(result.textures.isEmpty)
    }

    /// Revue B6-D — le contrôle de confinement extrait de `readPack` : la
    /// racine se donne avec ou sans barre finale, la racine elle-même n'est
    /// pas « dans » la racine, et `/a/bc` n'est pas dans `/a/b`.
    @Test func insideAcceptsARootWithATrailingSlash() {
        #expect(ContentPatcherObjects.isInside("/a/b/c.json", root: "/a/b/"))
        #expect(!ContentPatcherObjects.isInside("/a/bc/d.json", root: "/a/b"))
        #expect(!ContentPatcherObjects.isInside("/a/b", root: "/a/b"))
    }

    /// Le parc réel : `STARDEW_MODS_DIR` = dossier `Mods` du jeu installé.
    static let mods = ProcessInfo.processInfo.environment["STARDEW_MODS_DIR"]

    @Test(.enabled(if: mods != nil, "STARDEW_MODS_DIR absent — dossier Mods du jeu"))
    func theInstalledParkHasModObjects() throws {
        guard let mods = Self.mods else { return }
        let started = Date()
        let result = ContentPatcherObjects.cachedScan(modsFolder: URL(fileURLWithPath: mods), language: "fr")
        let seconds = Date().timeIntervalSince(started)
        // B6-D2b — le second passage doit venir de la mémoire du processus :
        // quasi immédiat, là où le premier balaye le parc entier.
        let again = Date()
        let kept = ContentPatcherObjects.cachedScan(modsFolder: URL(fileURLWithPath: mods), language: "fr")
        let keptSeconds = Date().timeIntervalSince(again)
        let count = result.objects.count + result.bigCraftables.count
        // Le message et la sortie portent les deux durées (attendu : une
        // lecture longue puis la mémoire ; au-delà de 15 s pour la première,
        // le compte rendu le signale sans optimiser dans cette tâche).
        print("parc : \(count) objets (\(result.objects.count) + \(result.bigCraftables.count)), "
              + "\(result.textures.count) textures, balayage \(seconds) s, mémoire \(keptSeconds) s")
        #expect(kept == result)
        #expect(keptSeconds < 5, "deuxième balayage \(keptSeconds) s — la mémoire ne sert pas")
        #expect(count >= 7_000, "\(count) objets de mods, balayage en \(seconds) s")
        #expect(!result.textures.isEmpty, "aucune texture de pack lue")
    }
}
