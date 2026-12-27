import Foundation
import Testing
@testable import StarHubTHCore

struct ModGroupSectionsTests {
    private func mod(_ f: String, enabled: Bool = true) -> ModItem {
        ModItem(uniqueId: "x.\(f)", name: f, folderName: f, version: "1", author: "", description: "",
                nexusUrl: "", nexusModId: "", isEnabled: enabled, dependencies: [], languages: [])
    }

    private func state(_ groups: [(String, [String])], collapsed: Set<String> = []) -> ModGroupsState {
        var s = ModGroupsState()
        for (name, folders) in groups {
            let id = try! s.createGroup(named: name).get()
            s.assign(folders, to: id)
            if collapsed.contains(name) { s.setCollapsed(group: id, true) }
        }
        return s
    }

    @Test func groupsFollowRankUngroupedLastEmptyHidden() {
        let s = state([("B", ["b1"]), ("A", ["a1"]), ("Empty", [])])
        let display = [mod("a1"), mod("z"), mod("b1", enabled: false)]
        let sections = ModGroupSections.sections(display: display, mode: .groups, state: s, category: { _ in nil })
        #expect(sections.map(\.title) == ["B", "A", nil])
        #expect(sections.map { $0.mods.map(\.folderName) } == [["b1"], ["a1"], ["z"]])
        #expect(sections[0].pausedCount == 1)
    }

    @Test func categoriesSortByNameUncategorizedLast() {
        let cats: [String: (Int, String)] = ["v": (4, "Visuels"), "a": (2, "Audio")]
        let sections = ModGroupSections.sections(display: [mod("v"), mod("n"), mod("a")], mode: .category,
                                              state: ModGroupsState(),
                                              category: { cats[$0.folderName].map { (id: $0.0, name: $0.1) } })
        #expect(sections.map(\.key) == [.category(2), .category(4), .uncategorized])
    }

    /// Review Focus 2 : on ne navigue ni ne sélectionne ce qu'on ne voit pas.
    @Test func navigationSkipsCollapsedGroups() {
        let s = state([("Open", ["o1"]), ("Folded", ["f1"])], collapsed: ["Folded"])
        let sections = ModGroupSections.sections(display: [mod("o1"), mod("f1"), mod("u")], mode: .groups,
                                              state: s, category: { _ in nil })
        #expect(ModGroupSections.navigationOrder(sections) == ["o1", "u"])
    }

    @Test func aFilterThatEmptiesAGroupHidesIt() {
        let s = state([("A", ["a1"]), ("B", ["b1"])])
        let sections = ModGroupSections.sections(display: [mod("b1")], mode: .groups, state: s, category: { _ in nil })
        #expect(sections.map(\.title) == ["B"])
    }

    // Liste continue, tâche 1 : le repli d'une catégorie de fin de liste (constat
    // de l'auteur : « ne fonctionne pas sur certaines catégories, celles en fin
    // de liste »). Ces tests lisent la logique de Core seule.
    private func categoryDisplay() -> (display: [ModItem], category: (ModItem) -> (id: Int, name: String)?) {
        let names = [1: "Alpha", 2: "Bravo", 3: "Charlie", 4: "Delta", 5: "Echo"]
        var cats: [String: (id: Int, name: String)] = [:]
        var display: [ModItem] = []
        for id in 1...5 { for n in 1...6 {
            let folder = "c\(id)m\(n)"
            cats[folder] = (id, names[id]!)
            display.append(mod(folder))
        } }
        display.append(mod("none1"))
        return (display, { cats[$0.folderName] })
    }

    @Test func collapsingTheLastCategoryCollapsesItsSection() {
        let (display, category) = categoryDisplay()
        var s = ModGroupsState()
        s.setCollapsed(.category(5), true)
        let sections = ModGroupSections.sections(display: display, mode: .category, state: s, category: category)
        #expect(sections.last { $0.key == .category(5) }?.collapsed == true)
        #expect(sections.filter(\.collapsed).count == 1)
        #expect(!ModGroupSections.navigationOrder(sections).contains("c5m1"))
    }

    @Test func collapsingUncategorizedCollapsesItsSection() {
        let (display, category) = categoryDisplay()
        var s = ModGroupsState()
        s.setCollapsed(.uncategorized, true)
        let sections = ModGroupSections.sections(display: display, mode: .category, state: s, category: category)
        #expect(sections.last?.key == .uncategorized)
        #expect(sections.last?.collapsed == true)
        #expect(!ModGroupSections.navigationOrder(sections).contains("none1"))
    }

    @Test func jumpsListEverySectionInDisplayOrder() {
        let (display, category) = categoryDisplay()
        let sections = ModGroupSections.sections(display: display, mode: .category, state: ModGroupsState(),
                                                 category: category)
        let jumps = ModGroupSections.jumps(sections)
        #expect(jumps.map(\.key) == [.category(1), .category(2), .category(3), .category(4), .category(5), .uncategorized])
        #expect(jumps.map(\.title) == ["Alpha", "Bravo", "Charlie", "Delta", "Echo", nil])
    }

    @Test func jumpsCarryCountAndCollapsedFlag() {
        let (display, category) = categoryDisplay()
        var s = ModGroupsState()
        s.setCollapsed(.category(2), true)
        let jumps = ModGroupSections.jumps(
            ModGroupSections.sections(display: display, mode: .category, state: s, category: category))
        #expect(jumps[1].count == 6)
        #expect(jumps[1].collapsed)
        #expect(!jumps[0].collapsed)
        #expect(jumps[5].count == 1)
    }

    @Test func setAllCollapsedCollapsesGroupsAndCategories() {
        var s = state([("A", ["a1"]), ("B", ["b1"])])
        let ids = s.groups.map(\.id)
        let keys: [ModSectionKey] = ids.map { .group($0) } + [.ungrouped, .category(3), .uncategorized]
        s.setAllCollapsed(keys, true)
        #expect(s.groups.allSatisfy { $0.collapsed })
        #expect(s.collapsedCategories == ["group:none", "category:3", "category:none"])
        s.setAllCollapsed(keys, false)
        #expect(s.groups.allSatisfy { !$0.collapsed })
        #expect(s.collapsedCategories.isEmpty)
    }

    @Test func setAllCollapsedIsIdempotent() {
        var s = state([("A", ["a1"])])
        let keys: [ModSectionKey] = [.group(s.groups[0].id), .category(1)]
        s.setAllCollapsed(keys, true)
        let once = s
        s.setAllCollapsed(keys, true)
        #expect(s == once)
    }
}
