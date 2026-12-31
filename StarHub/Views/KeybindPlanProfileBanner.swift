import SwiftUI

/// Native rounded callout banner shown on `ModProfilesView` when a profile
/// switch introduces keyboard collisions, offering one-click access to the
/// Keybind Plan sheet.
struct KeybindPlanProfileBanner: View {
    let viewModel: StarHubViewModel
    @ObservedObject var localization: LocalizationStore
    @ObservedObject private var service: KeybindScanService

    init(viewModel: StarHubViewModel, localization: LocalizationStore) {
        self.viewModel = viewModel
        self.localization = localization
        self.service = viewModel.keybindScanService
    }

    private var count: Int {
        guard viewModel.profilesStore.switchBannerPending, !service.isScanning else { return 0 }
        return service.report?.collisions.count ?? 0
    }

    var body: some View {
        if count > 0 {
            HStack(spacing: AppDesign.Spacing.md) {
                Image(systemName: "keyboard.badge.ellipsis")
                    .font(.title3)
                    .foregroundStyle(AppDesign.Color.warning)

                Text(localization.plural(L10n.KeybindPlan.profileBanner, count))
                    .font(.callout.weight(.medium))
                    .foregroundStyle(.primary)
                    .lineLimit(2)

                Spacer(minLength: AppDesign.Spacing.sm)

                Button(localization.L(L10n.KeybindPlan.propose)) {
                    viewModel.navigationStore.openKeybindPlan()
                }
                .buttonStyle(.bordered)
                .controlSize(.small)

                Button {
                    viewModel.profilesStore.dismissSwitchBanner()
                } label: {
                    Image(systemName: "xmark")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.borderless)
                .help(localization.L(L10n.KeybindPlan.profileBannerDismiss))
            }
            .padding(.horizontal, AppDesign.Spacing.md)
            .padding(.vertical, 10)
            .background(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(AppDesign.Color.warning.opacity(0.10))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .strokeBorder(AppDesign.Color.warning.opacity(0.22), lineWidth: 1)
            )
            .padding(.horizontal, AppDesign.Spacing.md)
            .padding(.vertical, AppDesign.Spacing.sm)
        }
    }
}
