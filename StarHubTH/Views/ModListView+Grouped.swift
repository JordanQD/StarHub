import SwiftUI

/// I-T21 lot 2 — la liste découpée par « Regrouper par » : sections, bandeaux,
/// pagination par places (`ModGroupSections`), et la carte de grille commune aux
/// deux rendus. Fichier à part : `ModListView.swift` est verrouillé par le
/// cliquet de taille.
extension ModListView {
    /// Le nom long de `vm` (§1.4) pour tout ce fichier.
    var viewModel: StarHubTHViewModel { vm }

    struct GroupedLayout {
        /// Vide hors regroupement : la liste est alors une section unique.
        let sections: [ModListSectionModel]
        /// L'ordre de navigation et de sélection : sans les sections repliées.
        let navigable: [ModItem]
    }

    func groupedLayout(_ display: [ModItem]) -> GroupedLayout {
        let grouping = ModGrouping(rawValue: groupingRaw) ?? .none
        guard grouping != .none, !display.isEmpty else { return GroupedLayout(sections: [], navigable: display) }
        let sections = ModGroupSections.sections(display: display, mode: grouping, state: viewModel.groups.state,
                                                 category: sectionCategory)
        return GroupedLayout(sections: sections, navigable: sections.filter { !$0.collapsed }.flatMap(\.mods))
    }

    func sectionCategory(_ mod: ModItem) -> (id: Int, name: String)? {
        viewModel.category(for: mod).map { (id: $0.id, name: $0.localizedName(localization.L)) }
    }

    func toggleCollapse(_ section: ModListSectionModel) {
        viewModel.groups.update { $0.setCollapsed(section.key, !section.collapsed) }
    }

    /// Le menu de saut (`ModListStatusBar`) : amène le bandeau en haut, puis
    /// remet la demande à `nil` pour qu'un même saut puisse se répéter.
    func scrollToSection(_ key: String?, proxy: ScrollViewProxy) {
        guard let key else { return }
        proxy.scrollTo(key, anchor: .top)
        listState.sectionJump = nil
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
        Picker(localization.L(L10n.Mods.grouping), selection: $groupingRaw) {
            Text(localization.L(L10n.Mods.groupingNone)).tag(ModGrouping.none.rawValue)
            Text(localization.L(L10n.Mods.groupingGroups)).tag(ModGrouping.groups.rawValue)
            Text(localization.L(L10n.Mods.groupingCategory)).tag(ModGrouping.category.rawValue)
        }
        .pickerStyle(.menu)
        .fixedSize()
        .help(localization.L(L10n.Mods.grouping))
    }

    /// Une carte de la grille — la même dans le rendu groupé et l'autre.
    @ViewBuilder
    func modGridCard(_ mod: ModItem) -> some View {
        let values = ModGridCardValues.card(
            mod: mod,
            versionPrefix: localization.L(L10n.Mods.versionPrefix),
            pictureURL: gridPictureURL(for: mod))
        let active = values.state == .active
        let age = filters.sort == .lastNexusUpdate
            ? viewModel.nexusLastUpdated(for: mod).map { NexusUpdateAge.line(for: $0) } : nil
        ModCard(title: values.title,
                subtitle: age.map { "\(values.subtitle) · \($0)" } ?? values.subtitle,
                thumbnailURL: values.thumbnailURL,
                // L'**état**, pas « installé » :
                // les deux se posent (P6).
                installedLabel: localization.L(active
                    ? L10n.Mods.cardActive
                    : L10n.Mods.cardPaused),
                badgeTint: active
                    ? AppDesign.Color.installed
                    : AppDesign.Color.paused,
                badgeSystemImage: active
                    ? "checkmark.circle.fill"
                    : "pause.circle.fill",
                // Assignée, Nexus ou dominante
                // d'un pack (`category(for:)`).
                category: viewModel.category(for: mod),
                neutralBadge: values.neutralBadge,
                endorsements: viewModel.nexusEndorsementCount(for: mod),
                endorsedByMe: ModEndorsement.isEndorsed(mod, viewModel: viewModel),
                usesDefaultArtwork: true,
                attributes: gridAttributes(for: mod),
                pageState: viewModel.nexusPageState(for: mod)?.state,
                L: localization.L,
                action: { viewModel.navigationStore.setViewingModDetail(mod) })
        .contextMenu { endorseMenuItem(mod) }
    }
}
