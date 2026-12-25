import Foundation
import Testing
@testable import StarHubTHCore

/// La lecture d'un pack Content Patcher (B6-D1) : `EditData` des deux tables
/// d'objets, `Load` de PNG, `Include`, jetons simples. Packs fabriqués dans
/// un dossier jetable — aucun jeu ni mod du parc dans le dépôt ; les PNG y
/// sont des octets quelconques (leur décodage est B6-D3).
struct ContentPatcherObjectsTests {
    /// Un dossier jetable avec le pack dedans (`content.json` à sa racine) ;
    /// `writeOutside` pose des fichiers **à côté** du pack pour prouver
    /// qu'on ne les lit jamais.
    private struct PackFixture {
        let home: URL
        let pack: URL
        init() {
            home = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
            pack = home.appendingPathComponent("[CP] Pack")
            try? FileManager.default.createDirectory(at: pack, withIntermediateDirectories: true)
        }
        @discardableResult
        func write(_ relative: String, _ text: String) -> URL { write(in: pack, relative, text) }
        @discardableResult
        func writeOutside(_ relative: String, _ text: String) -> URL { write(in: home, relative, text) }
        private func write(in base: URL, _ relative: String, _ text: String) -> URL {
            let url = base.appendingPathComponent(relative)
            try? FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            try? text.write(to: url, atomically: true, encoding: .utf8)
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

    @Test func anEditDataEntryWithItsLoadedPng() {
        let f = PackFixture()
        defer { f.remove() }
        f.write("content.json", #"""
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
        let png = f.write("assets/objects.png", "png")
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

    @Test func targetTokensInFromFile() {
        let f = PackFixture()
        defer { f.remove() }
        f.write("content.json", #"""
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
        let fig = f.write("assets/Fig.png", "png")
        let plum = f.write("assets/Plum.png", "png")
        let result = f.read(modId: "A")
        #expect(result.textures.count == 2)
        #expect(result.textures[ContentPatcherObjects.assetKey("Mods/A/Fig")] == Self.location(fig))
        #expect(result.textures[ContentPatcherObjects.assetKey("Mods/A/Plum")] == Self.location(plum))
    }

    @Test func configTokensUseDefaultThenConfigJson() {
        let f = PackFixture()
        defer { f.remove() }
        f.write("content.json", #"""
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
        f.write("config.json", #"{"Style": "Blue"}"#)
        #expect(f.read(modId: "A").objects["A_Fig"]?.texture == "Mods/A/Blue")
    }

    @Test func anIncludedFileIsRead() {
        let f = PackFixture()
        defer { f.remove() }
        f.write("content.json", #"""
        {
            "Changes": [
                { "Action": "Include", "FromFile": "patches/objects.json, patches/more.json" }
            ]
        }
        """#)
        f.write("patches/objects.json", #"""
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
        f.write("patches/more.json", #"{"Changes": [{"Action": "EditData", "Target": "Data/Objects", "Entries": {"A_Nut": {"Name": "Nut", "SpriteIndex": 2}}}]}"#)
        let result = f.read(modId: "A")
        #expect(result.objects["A_Plum"]?.spriteIndex == 1)
        #expect(result.objects["A_Nut"]?.spriteIndex == 2)
    }

    @Test func anUnresolvedTokenDropsTheEntry() {
        let f = PackFixture()
        defer { f.remove() }
        f.write("content.json", #"""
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

    @Test func aBannerCommentDoesNotSwallowThePack() {
        let f = PackFixture()
        defer { f.remove() }
        // La bannière `//****` de SVE : une regex de bloc y verrait une
        // ouverture `/*` et mangerait le fichier (mesure D0).
        f.write("content.json", """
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

    @Test func aPathOutsideThePackIsIgnored() {
        let f = PackFixture()
        defer { f.remove() }
        f.write("content.json", #"""
        {
            "Changes": [
                { "Action": "Include", "FromFile": "../other/content.json" },
                { "Action": "Load", "Target": "Mods/A/X", "FromFile": "../x.png" }
            ]
        }
        """#)
        // Les deux fichiers existent, hors du pack : jamais lus.
        f.writeOutside("other/content.json", #"{"Changes": [{"Action": "EditData", "Target": "Data/Objects", "Entries": {"A_Sneaky": {"Name": "Sneaky", "SpriteIndex": 0}}}]}"#)
        f.writeOutside("x.png", "png")
        let result = f.read(modId: "A")
        #expect(result.objects.isEmpty)
        #expect(result.bigCraftables.isEmpty)
        #expect(result.textures.isEmpty)
    }

    @Test func displayNameFromI18n() {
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
            let f = PackFixture(); defer { f.remove() }
            f.write("content.json", content)
            f.write("i18n/fr.json", #"{"fig.name": "Figue"}"#)
            #expect(f.read(modId: "A").objects["A_Fig"]?.displayName == "Figue")
        }
        do { // sans fr.json : default.json
            let f = PackFixture(); defer { f.remove() }
            f.write("content.json", content)
            f.write("i18n/default.json", #"{"fig.name": "Fig default"}"#)
            #expect(f.read(modId: "A").objects["A_Fig"]?.displayName == "Fig default")
        }
        do { // sans i18n : Name
            let f = PackFixture(); defer { f.remove() }
            f.write("content.json", content)
            #expect(f.read(modId: "A").objects["A_Fig"]?.displayName == "Fig")
        }
    }

    @Test func bigCraftablesHaveTheirCategory() {
        let f = PackFixture()
        defer { f.remove() }
        f.write("content.json", #"""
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

    @Test func absorbKeepsTheFirst() {
        let first = PackFixture()
        let second = PackFixture()
        defer { first.remove() }
        defer { second.remove() }
        first.write("content.json", #"""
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
        let a = first.write("assets/sheet.png", "a")
        second.write("content.json", #"""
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
        second.write("assets/sheet.png", "b")
        var result = first.read(modId: "A")
        result.absorb(second.read(modId: "A"))
        // Seule la clé absente entre : A_Fig et la texture du premier restent.
        #expect(result.objects["A_Fig"]?.spriteIndex == 1)
        #expect(result.objects["B_Plum"]?.spriteIndex == 7)
        #expect(result.textures[ContentPatcherObjects.assetKey("Mods/A/Objects")] == Self.location(a))
    }

    /// Le plan D1 : clés de `Changes` et de leurs champs sans casse (mesuré
    /// sur le parc : 193 `action` minuscules).
    @Test func actionAndFieldKeysAreCaseInsensitive() {
        let f = PackFixture()
        defer { f.remove() }
        f.write("content.json", #"""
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
}
