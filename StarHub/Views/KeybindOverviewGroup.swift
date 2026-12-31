import SwiftUI

/// C4-T13 — « tous les raccourcis » : chaque réglage de raccourci des mods
/// actifs, filtrable (tous / liés / en conflit / non assignés) et
/// cherchable. Les groupes de `KeybindReportSection` ne montrent que les
/// problèmes ; ici, l'inventaire — ce que Keybind Radar fait en jeu.
///
/// Le groupe compte des **réglages**, pas des combinaisons : « Conflits entre
/// mods (19) » plus haut compte des touches, « En conflit » ici compte les
/// réglages qui les portent (66 sur le parc réel). Le mot « réglages » est
/// dans les deux libellés de ce groupe pour que les deux chiffres ne se
/// lisent pas comme une contradiction.
///
/// Les compteurs par filtre ne sont pas dans le contrôle segmenté : quatre
/// segments français avec leur nombre (« Non assignés (68) ») tronquent en
/// fenêtre étroite. Le nombre de lignes affichées est posé dessous.
struct KeybindOverviewGroup: View {
    @ObservedObject var localization: LocalizationStore
    let bindings: [KeybindScanner.SettingBinding]
    @Binding var isExpanded: Bool
    var externalQuery: String = ""
    let openConfig: (String, [String]) -> Void

    @State private var filter: KeybindScanner.OverviewFilter = .bound

    private var effectiveQuery: String {
        externalQuery.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {
        let shown = KeybindScanner.overview(bindings, filter: filter, query: effectiveQuery)
        let title = String(format: localization.L(L10n.Keybinds.allHeader),
                           effectiveQuery.isEmpty ? bindings.count : shown.count)

        Section {
            if isExpanded {
                HStack(spacing: AppDesign.Spacing.md) {
                    filterPicker
                    Spacer(minLength: AppDesign.Spacing.sm)
                    Text(String(format: localization.L(L10n.Keybinds.filterCount), shown.count))
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                }

                if shown.isEmpty {
                    Text(localization.L(L10n.Keybinds.noMatch))
                        .font(.callout)
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .center)
                        .padding(.vertical, AppDesign.Spacing.sm)
                } else {
                    ForEach(shown) { binding in
                        row(binding)
                    }
                }
            }
        } header: {
            Button {
                withMotion(.snappy) { isExpanded.toggle() }
            } label: {
                HStack(spacing: AppDesign.Spacing.xs) {
                    Image(systemName: isExpanded ? "chevron.down" : "chevron.right")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                        .frame(width: 12)
                    Image(systemName: "list.bullet.rectangle")
                        .foregroundStyle(.secondary)
                    Text(title)
                        .foregroundStyle(.primary)
                    Spacer()
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
    }

    private var filterPicker: some View {
        Picker(localization.L(L10n.A11y.keybindFilter), selection: $filter) {
            Text(localization.L(L10n.Keybinds.filterAll)).tag(KeybindScanner.OverviewFilter.all)
            Text(localization.L(L10n.Keybinds.filterBound)).tag(KeybindScanner.OverviewFilter.bound)
            Text(localization.L(L10n.Keybinds.filterConflicts)).tag(KeybindScanner.OverviewFilter.conflicts)
            Text(localization.L(L10n.Keybinds.filterUnassigned)).tag(KeybindScanner.OverviewFilter.unassigned)
        }
        .pickerStyle(.segmented)
        .labelsHidden()
        .fixedSize()
    }

    private func row(_ binding: KeybindScanner.SettingBinding) -> some View {
        HStack(spacing: AppDesign.Spacing.sm) {
            Group {
                if binding.hasConflict {
                    Image(systemName: KeybindConflictStyle.glyph)
                        .font(.caption)
                        .foregroundStyle(KeybindConflictStyle.color(binding.conflict))
                        .frame(width: 16, height: 16)
                        .help(localization.L(L10n.Keybinds.conflictHelp))
                        .accessibilityLabel(localization.L(L10n.Keybinds.conflictHelp))
                } else {
                    Color.clear.frame(width: 16, height: 16)
                }
            }
            VStack(alignment: .leading, spacing: 1) {
                Text(binding.modName)
                    .font(.body.weight(.medium))
                    .lineLimit(1)
                    .truncationMode(.tail)
                Text(binding.keyPath.joined(separator: "."))
                    .font(.caption.monospaced())
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .truncationMode(.middle)
            }
            .layoutPriority(1)
            Spacer(minLength: AppDesign.Spacing.sm)
            keys(binding)
            KeybindConfigButton(localization: localization) { openConfig(binding.modID, binding.keyPath) }
        }
        .padding(.vertical, 2)
    }

    @ViewBuilder private func keys(_ binding: KeybindScanner.SettingBinding) -> some View {
        if binding.isUnassigned {
            Text(localization.L(L10n.Keybinds.unassignedValue))
                .font(.caption)
                .italic()
                .foregroundStyle(.secondary)
        } else {
            HStack(spacing: 4) {
                ForEach(binding.combos, id: \.self) { KeybindKeyChip(text: $0.display) }
            }
        }
    }
}
