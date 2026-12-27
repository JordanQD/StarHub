import Testing
@testable import StarHubTHCore

@Suite("Flèches dans la liste des mods")
struct ModListKeyStepTests {
    private let order = ["a", "b", "c", "d", "e"]

    private func step(_ current: String?, _ move: ModListKeyStep.Move) -> String? {
        ModListKeyStep.target(from: current, move: move, in: order)
    }

    @Test func descendreEtMonterDUnCran() {
        #expect(step("b", .next) == "c")
        #expect(step("c", .previous) == "b")
    }

    @Test func auxBoutsRienNeBouge() {
        #expect(step("e", .next) == nil)
        #expect(step("a", .previous) == nil)
    }

    @Test func sansSelectionBasPrendLePremier() { #expect(step(nil, .next) == "a") }

    @Test func sansSelectionHautPrendLeDernier() { #expect(step(nil, .previous) == "e") }

    /// Une sélection sortie du cadrage (filtre posé après coup) vaut « pas de sélection ».
    @Test func uneSelectionHorsCadrageRepartDesBouts() {
        #expect(step("zz", .next) == "a")
        #expect(step("zz", .previous) == "e")
    }

    @Test func debutEtFin() {
        #expect(step("c", .first) == "a")
        #expect(step("a", .last) == "e")
    }

    @Test func listeVide() {
        #expect(ModListKeyStep.target(from: nil, move: .next, in: []) == nil)
    }
}
