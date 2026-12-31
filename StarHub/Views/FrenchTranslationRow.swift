import SwiftUI

/// Flat native grouped `Form` section for a Nexus translation status bucket,
/// visually unified with `FrenchTranslationsWorklist`.
struct FrenchTranslationSection<Content: View>: View {
    let title: String
    let style: (color: Color, icon: String)
    let startsOpen: Bool
    @ViewBuilder let content: () -> Content

    var body: some View {
        Section {
            content()
        } header: {
            Text(title)
                .foregroundStyle(.primary)
        }
    }
}

/// Native grouped `Form` row for one mod in the Nexus community translations
/// section — unified single-primary-action rhythm matching `FrenchTranslationsWorklist`,
/// with secondary actions tucked into a trailing `…` menu & context menu.
struct FrenchTranslationRow: View {
    var viewModel: StarHubViewModel
    @ObservedObject var localization: LocalizationStore
    let mod: ModItem
    let candidate: FrenchTranslationSweep.Candidate
    let status: FrenchTranslationSweep.Status
    let openCommunity: () -> Void
    let openMod: () -> Void
    let openTranslation: () -> Void

    private var hasCommunityOffer: Bool {
        switch status {
        case .available, .updateAvailable: return true
        default: return false
        }
    }

    private var subtitleText: String? {
        switch status {
        case .available(let hits):
            return String(format: localization.L(L10n.FrTranslations.hitsFound), Int64(hits.count))
        case .updateAvailable(let newer):
            return newer.name
        case .installed, .installedUnverified, .failed, .nothingFound, .notSearched:
            return nil
        }
    }

    var body: some View {
        let getTitle = localization.L(L10n.FrTranslations.getTranslation)
        let searchTitle = localization.L(L10n.FrTranslations.worklistSearchNexus)
        let detailTitle = localization.L(L10n.FrTranslations.openMod)
        let translateTitle = localization.L(L10n.Profiles.translationOpen)

        HStack(alignment: .center, spacing: AppDesign.Spacing.md) {
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: AppDesign.Spacing.xs) {
                    Text(candidate.name)
                        .font(.body.weight(.medium))
                        .lineLimit(1)
                        .truncationMode(.middle)
                    if !candidate.isActive {
                        Text(localization.L(L10n.FrTranslations.paused))
                            .font(AppDesign.Font.iconXS(.medium))
                            .foregroundStyle(.secondary)
                            .padding(.horizontal, 5)
                            .padding(.vertical, 1)
                            .background(Color.secondary.opacity(AppDesign.Opacity.medium),
                                        in: RoundedRectangle(cornerRadius: 4))
                    }
                    if viewModel.translationHub.isBusy(mod.folderName) {
                        ProgressView().controlSize(.mini)
                    }
                }
                if let subtitleText {
                    Text(subtitleText)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .truncationMode(.middle)
                }
            }

            Spacer(minLength: AppDesign.Spacing.sm)

            HStack(spacing: AppDesign.Spacing.xs) {
                if hasCommunityOffer {
                    Button(getTitle, action: openCommunity)
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                } else {
                    Button(translateTitle, action: openTranslation)
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                }

                Menu {
                    if hasCommunityOffer {
                        Button(translateTitle, action: openTranslation)
                    } else {
                        Button(searchTitle, action: openCommunity)
                    }
                    Button(detailTitle, action: openMod)
                } label: {
                    Image(systemName: "ellipsis.circle")
                        .font(.body)
                        .foregroundStyle(.secondary)
                }
                .menuStyle(.borderlessButton)
                .menuIndicator(.hidden)
                .fixedSize()
            }
            .fixedSize()
        }
        .padding(.vertical, 2)
        .contentShape(Rectangle())
        .onTapGesture(count: 2) {
            if hasCommunityOffer { openCommunity() } else { openTranslation() }
        }
        .contextMenu {
            Button(hasCommunityOffer ? getTitle : searchTitle, action: openCommunity)
            Button(translateTitle, action: openTranslation)
            Button(detailTitle, action: openMod)
        }
    }
}

/// Dismissed Nexus translation hits, collapsible inside `Form().formStyle(.grouped)`.
struct DismissedTranslationHits: View {
    var viewModel: StarHubViewModel
    @ObservedObject var localization: LocalizationStore
    @State private var isOpen = false

    var body: some View {
        let dismissals = viewModel.translationSweep.verdicts.dismissals
        if !dismissals.isEmpty {
            Section {
                if isOpen {
                    ForEach(dismissals) { dismissal in
                        let rowTitle = String(format: localization.L(L10n.FrTranslations.dismissedRow),
                                              dismissal.hitName, dismissal.modName)
                        HStack(spacing: AppDesign.Spacing.sm) {
                            Text(rowTitle)
                                .font(.callout)
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                                .truncationMode(.middle)
                            Spacer(minLength: AppDesign.Spacing.sm)
                            Button(localization.L(L10n.FrTranslations.dismissedRestore)) {
                                if !viewModel.translationSweep.restore(dismissal) {
                                    viewModel.log("Translation restore failed for « \(dismissal.hitName) »", level: .warning)
                                }
                            }
                            .buttonStyle(.bordered)
                            .controlSize(.small)
                        }
                    }
                }
            } header: {
                Button {
                    withMotion(.snappy) { isOpen.toggle() }
                } label: {
                    HStack(spacing: AppDesign.Spacing.xs) {
                        Text(String(format: localization.L(L10n.FrTranslations.dismissedTitle), Int64(dismissals.count)))
                            .foregroundStyle(.secondary)
                        Spacer()
                        Image(systemName: isOpen ? "chevron.down" : "chevron.right")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(.tertiary)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
    }
}
