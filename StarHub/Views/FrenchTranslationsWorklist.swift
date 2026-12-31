import SwiftUI

/// Native grouped `Form` section for the local translation worklist inside `TranslationsView`.
struct FrenchTranslationsWorklist: View {
    @ObservedObject var localization: LocalizationStore
    let items: [TranslationWorkItem]
    let openTranslation: (String) -> Void
    let openModDetail: (String) -> Void

    var body: some View {
        if !items.isEmpty {
            Section {
                ForEach(items.sorted(by: TranslationWorklist.Order.remainingKeys.precedes)) { item in
                    row(item)
                }
            } header: {
                Text(String(format: localization.L(L10n.FrTranslations.segmentWorklist), items.count))
                    .foregroundStyle(.primary)
            }
        }
    }

    private func row(_ item: TranslationWorkItem) -> some View {
        let openTitle = localization.L(L10n.Profiles.translationOpen)
        let detailTitle = localization.L(L10n.FrTranslations.openMod)
        return HStack(alignment: .center, spacing: AppDesign.Spacing.md) {
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: AppDesign.Spacing.xs) {
                    Text(item.name)
                        .font(.body.weight(.medium))
                        .lineLimit(1)
                        .truncationMode(.middle)
                    if !item.isEnabled { pill(localization.L(L10n.FrTranslations.paused), .secondary) }
                    if item.isStale { pill(localization.L(L10n.Mods.frTranslationStale), AppDesign.Color.warning) }
                }
                if let coverage = item.coverage {
                    Text("\(coverage.displayPercent)%")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.secondary)
                }
            }

            Spacer(minLength: AppDesign.Spacing.sm)

            Button(openTitle) { openTranslation(item.folderName) }
                .buttonStyle(.bordered)
                .controlSize(.small)
                .fixedSize()
        }
        .padding(.vertical, 2)
        .contentShape(Rectangle())
        .onTapGesture(count: 2) { openTranslation(item.folderName) }
        .contextMenu {
            Button(openTitle) { openTranslation(item.folderName) }
            Button(detailTitle) { openModDetail(item.folderName) }
        }
    }

    private func pill(_ text: String, _ color: Color) -> some View {
        Text(text)
            .font(AppDesign.Font.iconXS(.medium))
            .foregroundStyle(color)
            .padding(.horizontal, 5)
            .padding(.vertical, 1)
            .background(color.opacity(AppDesign.Opacity.medium), in: RoundedRectangle(cornerRadius: 4))
    }
}
