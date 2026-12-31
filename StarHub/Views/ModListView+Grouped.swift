import SwiftUI

extension ModListView {
    var viewModel: StarHubViewModel { vm }

    func groupedSections(_ display: [ModItem]) -> [ModListSectionModel] {
        ModGroupSections.sections(display: display, mode: ModGrouping(rawValue: groupingRaw) ?? .none,
                                  state: vm.groups.state, category: sectionCategory)
    }

    func sectionCategory(_ mod: ModItem) -> (id: Int, name: String)? {
        viewModel.category(for: mod).map { (id: $0.id, name: $0.localizedName(localization.L)) }
    }

    func toggleCollapse(_ section: ModListSectionModel) {
        viewModel.groups.update { $0.setCollapsed(section.key, !section.collapsed) }
    }

    /// Un saut vers un mod (journaux, diagnostics) ouvre sa section si elle
    /// est repliée : l'écran conduit au mod, pas à un bandeau.
    func revealInGroups(_ mod: ModItem) {
        let grouping = ModGrouping(rawValue: groupingRaw) ?? .none
        guard grouping != .none,
              let section = ModGroupSections.sections(display: [mod], mode: grouping, state: viewModel.groups.state,
                                                   category: sectionCategory).first,
              section.collapsed else { return }
        viewModel.groups.update { $0.setCollapsed(section.key, false) }
    }

    /// « Regrouper par » : aucun, mes groupes, catégorie.
    var groupingPicker: some View {
        let title = localization.L(L10n.Mods.grouping)
        return Menu {
            Picker(title, selection: $groupingRaw) {
                Text(localization.L(L10n.Mods.groupingNone)).tag(ModGrouping.none.rawValue)
                Text(localization.L(L10n.Mods.groupingCategory)).tag(ModGrouping.category.rawValue)
                Divider()
                Text(localization.L(L10n.Mods.groupingGroups)).tag(ModGrouping.groups.rawValue)
            }
            .pickerStyle(.inline)
        } label: {
            Label(title, systemImage: "square.grid.3x2")
        }
        .help(localization.L(L10n.Mods.grouping))
    }
}
