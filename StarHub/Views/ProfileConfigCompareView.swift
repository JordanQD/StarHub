import SwiftUI

/// Native macOS Sheet comparing a mod's `config.json` across two profiles (read-only).
struct ProfileConfigCompareView: View {
    var vm: StarHubViewModel
    @ObservedObject var localization: LocalizationStore
    let mod: ModItem
    let other: ModProfile
    @Binding var isPresented: Bool
    var embedded = false

    @State private var diffs: [ConfigKeyDiff] = []
    @State private var unparseable = false
    @State private var missing = false

    private var activeName: String {
        vm.modProfiles.first(where: { $0.id == vm.activeProfileId })?.name ?? ""
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(String(format: localization.L(L10n.Mods.profileConfigDiffTitle),
                                mod.name, activeName, other.name))
                        .font(.headline)
                        .accessibilityAddTraits(.isHeader)
                    Text(localization.L(L10n.Mods.profileConfigDiffNote))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer()
            }
            .padding(.horizontal, AppDesign.Spacing.xl)
            .padding(.vertical, AppDesign.Spacing.md)
            .background(.bar)

            Divider()

            if missing {
                ContentUnavailableView {
                    Label(localization.L(L10n.Mods.profileConfigDiffMissing), systemImage: "doc.questionmark")
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if unparseable {
                ContentUnavailableView {
                    Label(localization.L(L10n.Mods.profileConfigDiffUnparseable), systemImage: "exclamationmark.triangle")
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if diffs.isEmpty {
                ContentUnavailableView {
                    Label(localization.L(L10n.Mods.profileConfigDiffNone), systemImage: "checkmark.circle")
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ConfigDiffList(localization: localization, diffs: diffs, nameA: activeName, nameB: other.name)
            }

            Divider()

            HStack {
                Spacer()
                Button(embedded ? "‹ " + localization.L(L10n.Main.navBack) : localization.L(L10n.Main.close)) {
                    isPresented = false
                }
                .keyboardShortcut(.cancelAction)
            }
            .padding(.horizontal, AppDesign.Spacing.xl)
            .padding(.vertical, AppDesign.Spacing.md)
            .background(.bar)
        }
        .frame(minWidth: embedded ? nil : 680, idealWidth: embedded ? nil : 720,
               minHeight: embedded ? nil : 480, idealHeight: embedded ? nil : 540)
        .onAppear {
            guard let active = vm.modProfiles.first(where: { $0.id == vm.activeProfileId }),
                  vm.profileConfigText(mod: mod, profile: active) != nil,
                  vm.profileConfigText(mod: mod, profile: other) != nil else {
                missing = true
                return
            }
            if let result = vm.profileConfigDiffs(mod: mod, other: other) {
                diffs = result
            } else {
                unparseable = true
            }
        }
    }
}
