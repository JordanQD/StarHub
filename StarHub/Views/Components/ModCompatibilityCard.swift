import SwiftUI

/// La compatibilité, en tête de l'onglet Aperçu : le verdict de smapi.io et ce
/// que l'auteur en dit dans sa description (`CompatibilityNote`), réunis au
/// lieu d'être, l'un dans Santé, l'autre sous toute la description.
///
/// Inconnu de smapi.io — deux tiers du parc — se dit en clair, sans coche.
/// Un verdict qui demande une décision renvoie à Santé, où vivent ses liens.
struct ModCompatibilityCard: View {
    var viewModel: StarHubViewModel
    @ObservedObject var localization: LocalizationStore
    let live: ModItem
    /// La note de l'auteur, déjà extraite des blocs de la description.
    let note: CompatibilityNote?
    let onShowHealth: () -> Void

    private enum Verdict { case ok, attention(ModCompatibility.Status), unknown }

    private var verdict: Verdict {
        if let warning = viewModel.compatibilityWarning(for: live) { return .attention(warning.verdict.status) }
        return live.components.contains { viewModel.modCompatibility[$0.uniqueId] != nil } ? .ok : .unknown
    }

    var body: some View {
        let verdict = verdict
        VStack(alignment: .leading, spacing: AppDesign.Spacing.sm) {
            HStack(alignment: .center, spacing: AppDesign.Spacing.md) {
                Image(systemName: icon(verdict))
                    .font(.title3)
                    .foregroundStyle(tint(verdict))
                    .frame(width: 26, alignment: .center)
                VStack(alignment: .leading, spacing: 2) {
                    Text(localization.L(L10n.ModCompat.cardTitle))
                        .font(.headline)
                    Text(line(verdict))
                        .font(.footnote)
                        .foregroundStyle(lineColor(verdict))
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: AppDesign.Spacing.sm)
                if case .attention = verdict {
                    Button(localization.L(L10n.ModCompat.seeHealth), action: onShowHealth)
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                }
            }
            if let note {
                Divider()
                Text(localization.L(L10n.Mods.compatibilityNote))
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                DescriptionBlocksView(blocks: note.blocks, vm: viewModel, localization: localization)
            }
        }
        .padding(AppDesign.Spacing.md)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(nsColor: .controlBackgroundColor), in: RoundedRectangle(cornerRadius: AppDesign.Radius.lg, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: AppDesign.Radius.lg, style: .continuous)
            .strokeBorder(tint(verdict).opacity(0.45), lineWidth: 1))
    }

    private func line(_ verdict: Verdict) -> String {
        switch verdict {
        case .ok:                 return localization.L(L10n.ModCompat.smapiOk)
        case .attention(let s):   return "\(CompatibilityWarning.label(s, localization)) — \(localization.L(L10n.Mods.compatSource))"
        case .unknown:            return localization.L(note == nil ? L10n.ModCompat.smapiUnknownNoNote
                                                                    : L10n.ModCompat.smapiUnknown)
        }
    }

    private func icon(_ verdict: Verdict) -> String {
        switch verdict {
        case .ok:        return "checkmark.seal.fill"
        case .attention: return "exclamationmark.triangle.fill"
        case .unknown:   return "questionmark"
        }
    }

    private func tint(_ verdict: Verdict) -> Color {
        switch verdict {
        case .ok:                 return AppDesign.Color.success
        case .attention(let s):   return CompatibilityWarning.tint(s)
        case .unknown:            return .gray
        }
    }

    private func lineColor(_ verdict: Verdict) -> Color {
        if case .attention(let s) = verdict { return CompatibilityWarning.tint(s) }
        return .secondary
    }
}
