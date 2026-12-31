import SwiftUI

/// Rounded macOS callout banner shown on `ModDetailView` when an update is available.
struct ModUpdateBanner: View {
    let pending: PendingModUpdates.Pending
    var vm: StarHubViewModel
    @ObservedObject var localization: LocalizationStore

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 10, style: .continuous)
        HStack(spacing: AppDesign.Spacing.md) {
            Label(String(format: localization.L(L10n.Updates.availableVersion), pending.availableVersion),
                  systemImage: "arrow.up.circle.fill")
                .font(.subheadline.weight(.medium))
                .foregroundStyle(Color.accentColor)
                .frame(maxWidth: .infinity, alignment: .leading)

            switch pending.source {
            case .nexus(let uniqueId):
                if let update = vm.nexusUpdates.first(where: { $0.uniqueId == uniqueId }) {
                    NexusUpdateActions(update: update, vm: vm, localization: localization)
                        .controlSize(.small)
                        .layoutPriority(1)
                }
            case .smapi(let url):
                Button {
                    if let link = URL(string: url) { NSWorkspace.shared.open(link) }
                } label: {
                    Label(localization.L(L10n.Updates.openSmapiPage), systemImage: "arrow.up.forward.square")
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
                .layoutPriority(1)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(Color.accentColor.opacity(0.10), in: shape)
        .overlay(shape.strokeBorder(Color.accentColor.opacity(0.22), lineWidth: 0.5))
    }
}
