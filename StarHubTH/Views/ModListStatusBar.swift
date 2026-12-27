import SwiftUI

/// Le pied fixe de la liste continue : le compte du cadrage (dont les mods en
/// pause — la liste n'a plus de pages pour le dire) et, sous « Regrouper par »,
/// le menu de saut vers une section et « Tout replier / Tout déplier ».
struct ModListStatusBar: View {
    let total: Int
    let paused: Int
    let jumps: [ModSectionJump]
    var viewModel: StarHubTHViewModel
    @ObservedObject var localization: LocalizationStore
    @ObservedObject var listState: ModListState

    private func title(_ jump: ModSectionJump) -> String {
        jump.title ?? localization.L(jump.key == .uncategorized ? L10n.Mods.groupUncategorized : L10n.Mods.groupUngrouped)
    }

    var body: some View {
        HStack(spacing: AppDesign.Spacing.sm) {
            Text(String(format: localization.L(L10n.Mods.listStatus), Int64(total), Int64(paused)))
                .font(AppDesign.Font.footnote).foregroundStyle(.secondary).monospacedDigit()
            Spacer()
            if !jumps.isEmpty { jumpMenu }
        }
        .padding(.horizontal, AppDesign.Spacing.xl)
        .padding(.vertical, AppDesign.Spacing.sm)
        .background(Color(nsColor: .controlBackgroundColor))
    }

    /// Icône seule + infobulle : lisible à 560 pt, jamais tronqué.
    private var jumpMenu: some View {
        Menu {
            Button(localization.L(L10n.Mods.collapseAll)) { setAll(collapsed: true) }
                .disabled(jumps.allSatisfy { $0.collapsed })
            Button(localization.L(L10n.Mods.expandAll)) { setAll(collapsed: false) }
                .disabled(jumps.allSatisfy { !$0.collapsed })
            Divider()
            ForEach(jumps, id: \.key) { jump in
                Button("\(title(jump)) (\(jump.count))") { jumpTo(jump) }
            }
        } label: {
            Image(systemName: "list.bullet.indent").accessibilityLabel(localization.L(L10n.Mods.jumpMenu))
        }
        .menuStyle(.borderlessButton).menuIndicator(.hidden).fixedSize()
        .help(localization.L(L10n.Mods.jumpMenu))
    }

    private func setAll(collapsed: Bool) {
        viewModel.groups.update { $0.setAllCollapsed(jumps.map(\.key), collapsed) }
    }

    /// Une section repliée s'ouvre avant le saut : l'écran conduit aux mods.
    private func jumpTo(_ jump: ModSectionJump) {
        if jump.collapsed { viewModel.groups.update { $0.setCollapsed(jump.key, false) } }
        listState.sectionJump = jump.key.collapseKey
    }
}
