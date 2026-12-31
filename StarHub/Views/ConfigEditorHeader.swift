import SwiftUI

/// Compact macOS bar for the mod config editor: shows the edited file subtitle
/// alongside the Visual / Code segmented mode switch (the mod name already lives
/// in the native window title bar).
struct ConfigEditorHeader: View {
    let mod: ModItem
    @ObservedObject var localization: LocalizationStore
    @Binding var selectedTab: Int

    var body: some View {
        SplitRow(spacing: AppDesign.Spacing.md) {
            Text(String(format: localization.L(L10n.Settings.configHeaderSubtitle), mod.folderName))
                .font(AppDesign.Font.footnote)
                .foregroundStyle(.secondary)
                .truncatedHelp(mod.folderName, mode: .middle)
        } trailing: {
            Picker(localization.L(L10n.A11y.configEditorMode), selection: $selectedTab) {
                Text(localization.L(L10n.Settings.configVisualEditor)).tag(0)
                Text(localization.L(L10n.Settings.configCodeEditor)).tag(1)
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .fixedSize()
        }
        .padding(.horizontal, AppDesign.Spacing.xl)
        .padding(.vertical, AppDesign.Spacing.sm)
        .background(.bar)
    }
}
