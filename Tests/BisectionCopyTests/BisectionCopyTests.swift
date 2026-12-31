import Testing
import Foundation

/// Garde-fou de vocabulaire. La fonctionnalité s'adresse à quelqu'un dont le jeu
/// plante, pas à quelqu'un qui débogue : on parle de « mettre en pause » et non
/// de « désactiver », de « mod à l'origine du problème » et non de « candidat ».
/// Sans ce garde-fou, le jargon reviendrait par une clé ajoutée dans six mois
/// sans y penser.
struct BisectionCopyTests {
    private static let banned = [
        "bissection", "bisection", "dichotom", "itération", "iteration",
        "toggle", "verdict", "c#", ".dll", "désactiver", "disable",
        "candidat", "suspect", "closure", "fermeture",
    ]

    private func strings(_ locale: String) throws -> [String: String] {
        let url = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .appendingPathComponent("assets/Localizable.xcstrings")
        let data = try Data(contentsOf: url)
        let root = try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])
        let all = try #require(root["strings"] as? [String: Any])
        var result: [String: String] = [:]
        for (key, raw) in all where key.hasPrefix("bisect_") {
            guard let entry = raw as? [String: Any],
                  let locs = entry["localizations"] as? [String: Any],
                  let loc = locs[locale] as? [String: Any],
                  let unit = loc["stringUnit"] as? [String: Any],
                  let value = unit["value"] as? String else { continue }
            result[key] = value
        }
        return result
    }

    @Test func everyBisectStringExistsInBothLocales() throws {
        let en = try strings("en"), fr = try strings("fr")
        #expect(!en.isEmpty)
        #expect(Set(en.keys) == Set(fr.keys))
    }

    @Test func noVisibleStringUsesJargon() throws {
        for locale in ["en", "fr"] {
            for (key, value) in try strings(locale) {
                let lowered = value.lowercased()
                for word in Self.banned where lowered.contains(word) {
                    Issue.record("\(locale).json / \(key) contient « \(word) » : \(value)")
                }
            }
        }
    }
}
