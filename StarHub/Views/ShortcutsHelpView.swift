import SwiftUI

/// L'aide des raccourcis clavier, ouverte depuis les Réglages ou par ⌘/ (menu Aide).
///
/// Tout vient de `KeyboardShortcutCatalog` (Core) : la vue ne décide d'aucun
/// raccourci, elle les dessine — touches en pastilles, action à côté.
struct ShortcutsHelpView: View {
    @ObservedObject var localization: LocalizationStore
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text(localization.L(L10n.Shortcuts.title))
                    .font(.headline)
                    .accessibilityAddTraits(.isHeader)
                Spacer()
            }
            .padding(.horizontal, AppDesign.Spacing.xl)
            .padding(.vertical, AppDesign.Spacing.md)
            .background(.bar)

            Divider()

            Form {
                ForEach(KeyboardShortcutCatalog.groups()) { group in
                    Section {
                        ForEach(group.entries) { entry in
                            row(entry)
                        }
                    } header: {
                        Label(localization.L(group.titleKey), systemImage: Self.icon(for: group.titleKey))
                    }
                }
            }
            .formStyle(.grouped)

            Divider()
            HStack {
                Spacer()
                Button(localization.L(L10n.Main.close)) { dismiss() }
                    .keyboardShortcut(.cancelAction)
            }
            .padding(.horizontal, AppDesign.Spacing.xl)
            .padding(.vertical, AppDesign.Spacing.md)
            .background(.bar)
        }
        .frame(width: 480, height: 560)
    }

    private func row(_ entry: ShortcutEntry) -> some View {
        LabeledContent {
            HStack(spacing: 3) {
                ForEach(Array(entry.keys.enumerated()), id: \.offset) { _, key in
                    if key == ShortcutEntry.or {
                        Text("/").font(.caption).foregroundStyle(.secondary)
                    } else {
                        keycap(key)
                    }
                }
            }
        } label: {
            Text(localization.L(entry.labelKey))
                .fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(localization.L(entry.labelKey))
        .accessibilityValue(entry.keys.filter { $0 != ShortcutEntry.or }.joined(separator: " "))
    }

    private func keycap(_ key: String) -> some View {
        Text(key)
            .font(.caption.monospaced().weight(.medium))
            .frame(minWidth: 20)
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(Color(nsColor: .controlBackgroundColor), in: RoundedRectangle(cornerRadius: 4, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 4, style: .continuous)
                    .strokeBorder(Color.primary.opacity(0.18), lineWidth: 0.75)
            )
    }

    /// Le glyphe d'un groupe de raccourcis.
    private static func icon(for titleKey: String) -> String {
        switch titleKey {
        case L10n.Shortcuts.groupScreens:    return "sidebar.left"
        case L10n.Shortcuts.groupNavigation: return "arrow.triangle.turn.up.right.diamond"
        case L10n.Shortcuts.groupModList:    return "list.bullet"
        case L10n.Shortcuts.groupPalette:    return "command"
        case L10n.Shortcuts.groupDialogs:    return "macwindow"
        default:                             return "app"
        }
    }
}
