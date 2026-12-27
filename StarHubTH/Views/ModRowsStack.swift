import SwiftUI

/// Les lignes d'une section de la liste des mods — partagées par la section
/// unique (`ModSectionGroup`) et les sections des groupes (I-T21).
struct ModRowsStack: View {
    let mods: [ModItem]
    var viewModel: StarHubTHViewModel
    @ObservedObject var localization: LocalizationStore
    @ObservedObject var listState: ModListState

    /// Mesure temporaire de la pagination (`ModListMeasureMode`) : lu une
    /// fois par vue, l'app se relance pour changer de mode.
    private let lazyRows = ModListMeasureMode.current().lazyRows

    var body: some View {
        Group {
            if lazyRows {
                LazyVStack(spacing: 0) { rows }
            } else {
                VStack(spacing: 0) { rows }
            }
        }
        .padding(.vertical, -8)
        // E2 — sous ce seuil, les colonnes fixes (~470 pt de méta) mettaient
        // chaque valeur seule sur sa ligne : trois mods par écran à 821 pt.
        .background(GeometryReader { proxy in
            Color.clear.onAppear { compact = proxy.size.width < Self.compactWidth }
                .onChange(of: proxy.size.width) { _, width in compact = width < Self.compactWidth }
        })
        .environment(\.modRowCompact, compact)
    }

    @ViewBuilder private var rows: some View {
            ForEach(Array(mods.enumerated()), id: \.element.id) { idx, mod in
                if mod.isGroup, let children = mod.children {
                    ModGroupRow(mod: mod, children: children, vm: viewModel, localization: localization, listState: listState)
                } else {
                    ModListRow(mod: mod, vm: viewModel, localization: localization, listState: listState,
                               isChild: false, isGroupHeader: false, isExpanded: .constant(false))
                        .contentShape(Rectangle())
                        .onTapGesture { listState.clickRow(mod.folderName, viewModel: viewModel) }
                }
                if idx < mods.count - 1 {
                    Rectangle()
                        .fill(Color.primary.opacity(AppDesign.Opacity.subtle))
                        .frame(height: 1)
                        .padding(.leading, 48)
                        .padding(.vertical, 2)
                }
            }
    }

    @State private var compact = false
    private static let compactWidth: CGFloat = 640
}
