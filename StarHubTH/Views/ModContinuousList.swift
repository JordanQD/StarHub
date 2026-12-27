import SwiftUI

/// La liste des mods **continue** : un seul `LazyVStack` aux bandeaux collants,
/// une `Section` par section. Mesure du 2026-12-27 (parc de 1 157 mods) : un
/// `VStack` continu pèse 3,25 Go et gèle plus de 33 s ; les lignes ne doivent
/// donc **jamais** être rangées dans un conteneur par section — elles sont des
/// enfants directs du `LazyVStack` (`ForEach` nu, sans modificateur : un
/// modificateur sur un `ForEach` s'appliquerait à chaque ligne).
struct ModContinuousList<Card: View>: View {
    /// Les mods à plat quand aucun regroupement n'est choisi.
    let display: [ModItem]
    /// Vide hors « Regrouper par ».
    let sections: [ModListSectionModel]
    let plainTitle: String
    let layout: ModListView.ModsListLayout
    var viewModel: StarHubTHViewModel
    @ObservedObject var localization: LocalizationStore
    @ObservedObject var listState: ModListState
    let onToggleCollapse: (ModListSectionModel) -> Void
    @ViewBuilder let card: (ModItem) -> Card

    /// E2 — sous ce seuil, les colonnes fixes (~470 pt de méta) mettaient
    /// chaque valeur seule sur sa ligne : trois mods par écran à 821 pt.
    @State private var compact = false
    private static var compactWidth: CGFloat { 640 }

    var body: some View {
        LazyVStack(alignment: .leading, spacing: 0, pinnedViews: [.sectionHeaders]) {
            if sections.isEmpty {
                Section {
                    content(of: display)
                } header: {
                    plainHeader
                }
            } else {
                ForEach(sections, id: \.key) { section in
                    Section {
                        if !section.collapsed { content(of: section.mods) }
                    } header: {
                        sectionHeader(section)
                    }
                }
            }
        }
        // Une seule mesure de largeur pour toute la liste.
        .background(GeometryReader { proxy in
            Color.clear.onAppear { compact = proxy.size.width < Self.compactWidth }
                .onChange(of: proxy.size.width) { _, width in compact = width < Self.compactWidth }
        })
        .environment(\.modRowCompact, compact)
    }

    private var plainHeader: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(verbatim: plainTitle)
                .font(AppDesign.Font.body(.bold))
                .accessibilityAddTraits(.isHeader)
                .padding(.vertical, AppDesign.Spacing.xs)
                .frame(maxWidth: .infinity, alignment: .leading)
            Divider()
        }
        .background(Color(nsColor: .controlBackgroundColor))
    }

    private func sectionHeader(_ section: ModListSectionModel) -> some View {
        VStack(spacing: 0) {
            ModListSectionHeader(section: section, viewModel: viewModel, localization: localization,
                                 listState: listState) { onToggleCollapse(section) }
            Divider()
        }
        .id(section.key.collapseKey)
    }

    @ViewBuilder
    private func content(of mods: [ModItem]) -> some View {
        switch layout {
        case .list:
            ForEach(mods) { mod in row(mod, isLast: mod.id == mods.last?.id) }
        case .grid:
            // Une grille paresseuse par section : ses cartes ne se créent qu'à l'écran.
            LazyVGrid(columns: [GridItem(.adaptive(minimum: AppDesign.Grid.minCardWidth),
                                         spacing: AppDesign.Grid.gutter)],
                      spacing: AppDesign.Grid.gutter) {
                ForEach(mods) { mod in card(mod) }
            }
            .padding(.vertical, AppDesign.Spacing.sm)
        }
    }

    @ViewBuilder
    private func row(_ mod: ModItem, isLast: Bool) -> some View {
        if mod.isGroup, let children = mod.children {
            ModGroupRow(mod: mod, children: children, vm: viewModel, localization: localization, listState: listState)
        } else {
            ModListRow(mod: mod, vm: viewModel, localization: localization, listState: listState,
                       isChild: false, isGroupHeader: false, isExpanded: .constant(false))
                .contentShape(Rectangle())
                .onTapGesture { listState.clickRow(mod.folderName, viewModel: viewModel) }
        }
        if !isLast {
            Rectangle()
                .fill(Color.primary.opacity(AppDesign.Opacity.subtle))
                .frame(height: 1)
                .padding(.leading, 48)
                .padding(.vertical, 2)
        }
    }
}
