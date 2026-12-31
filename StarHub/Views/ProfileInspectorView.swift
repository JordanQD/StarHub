import SwiftUI

/// Native right `.inspector` panel for `ModProfilesView` (MD-10), replacing the
/// modal `ProfileDiagnosticsView` sheet with live Finder-style profile metadata,
/// diagnostics (missing mods & dependency gaps), apply preview, per-profile configs,
/// translation progress, and standard bottom action buttons.
struct ProfileInspectorView: View {
    var viewModel: StarHubViewModel
    @ObservedObject var localization: LocalizationStore
    let profile: ModProfile
    let isActive: Bool
    let onActivate: () -> Void
    let onManageMods: () -> Void
    let onOpenTranslation: (String) -> Void

    private struct Comparison: Identifiable {
        let mod: ModItem
        let other: ModProfile
        var id: String { "\(mod.folderName):\(other.id.uuidString)" }
    }

    @State private var missing: [MissingProfileMod] = []
    @State private var gaps: [ProfileDependencyGap] = []
    @State private var translation: ProfileTranslationSummary?
    @State private var configs = ProfileConfigOverview(storedFolders: [], installed: [])
    @State private var preview: ProfileApplyPreview?
    @State private var comparison: Comparison?

    private var issueCount: Int { missing.count + gaps.count }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: AppDesign.Spacing.lg) {
                // Header
                VStack(alignment: .leading, spacing: 3) {
                    Text(profile.name)
                        .font(.title3.weight(.semibold))
                        .foregroundStyle(.primary)
                    Text(isActive
                         ? localization.L(L10n.Profiles.active)
                         : "\(profile.enabledModIds.count) \(localization.L(L10n.Profiles.colMods))")
                        .font(.callout)
                        .foregroundStyle(isActive ? AppDesign.Color.installed : .secondary)
                }

                // Metadata Info
                VStack(alignment: .leading, spacing: 0) {
                    Text(localization.L(L10n.Mods.tabOverview))
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.primary)
                        .padding(.bottom, 6)

                    FinderInspectorInfoRow(
                        label: localization.L(L10n.Profiles.colMods),
                        value: "\(profile.enabledModIds.count)"
                    )
                    Divider()
                    FinderInspectorInfoRow(
                        label: localization.L(L10n.Profiles.colIssues),
                        value: "\(issueCount)"
                    )
                    if configs.total > 0 {
                        Divider()
                        FinderInspectorInfoRow(
                            label: localization.L(L10n.Profiles.colConfigs),
                            value: "\(configs.total)"
                        )
                    }
                    if let summary = translation, !summary.isEmpty {
                        Divider()
                        FinderInspectorInfoRow(
                            label: localization.L(L10n.Mods.diffTab),
                            value: "\(summary.displayPercent)%"
                        )
                    }
                }

                // Missing Mods
                if !missing.isEmpty {
                    VStack(alignment: .leading, spacing: AppDesign.Spacing.sm) {
                        Text(localization.L(L10n.Profiles.sectionMissing))
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.primary)
                        ForEach(missing) { mod in
                            missingRow(mod)
                        }
                    }
                }

                // Dependency Gaps
                if !gaps.isEmpty {
                    VStack(alignment: .leading, spacing: AppDesign.Spacing.sm) {
                        Text(localization.L(L10n.Profiles.sectionDependencies))
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.primary)
                        ForEach(gaps) { gap in
                            gapRow(gap)
                        }
                    }
                }

                // Apply Preview (only when switching would make changes)
                if let preview, !preview.isEmpty {
                    VStack(alignment: .leading, spacing: AppDesign.Spacing.xs) {
                        Text(localization.L(L10n.ProfilePreview.section))
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.primary)
                        ProfilePreviewSection(
                            localization: localization,
                            preview: preview,
                            isScanning: viewModel.scanStore.scanProgress != nil
                        )
                    }
                }

                // Per-Profile Configs
                if configs.total > 0 {
                    VStack(alignment: .leading, spacing: AppDesign.Spacing.sm) {
                        Text(localization.L(L10n.Profiles.sectionConfigs))
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.primary)
                        ProfileConfigsSection(
                            viewModel: viewModel,
                            localization: localization,
                            profile: profile,
                            overview: configs
                        ) { mod, other in
                            comparison = Comparison(mod: mod, other: other)
                        }
                    }
                }

                // Pending Translations
                if let summary = translation, !summary.pending.isEmpty {
                    VStack(alignment: .leading, spacing: AppDesign.Spacing.sm) {
                        Text(localization.L(L10n.Profiles.sectionTranslation))
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.primary)
                        ForEach(summary.pending.prefix(8)) { mod in
                            HStack(spacing: AppDesign.Spacing.sm) {
                                VStack(alignment: .leading, spacing: 1) {
                                    Text(mod.name)
                                        .font(.callout)
                                        .foregroundStyle(.primary)
                                        .lineLimit(1)
                                        .truncationMode(.middle)
                                    Text("\(mod.displayPercent)%")
                                        .font(.caption.monospacedDigit())
                                        .foregroundStyle(.secondary)
                                }
                                Spacer(minLength: AppDesign.Spacing.xs)
                                Button(localization.L(L10n.Profiles.translationOpen)) {
                                    onOpenTranslation(mod.folderName)
                                }
                                .buttonStyle(.bordered)
                                .controlSize(.small)
                            }
                        }
                    }
                }
            }
            .padding(AppDesign.Spacing.lg)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            VStack(spacing: 0) {
                Divider()
                HStack(spacing: AppDesign.Spacing.sm) {
                    Spacer()
                    if isActive {
                        Button(localization.L(L10n.Profiles.manageMods), action: onManageMods)
                            .buttonStyle(.borderedProminent)
                            .disabled(viewModel.isApplyingProfile)
                    } else {
                        Button(localization.L(L10n.Profiles.manageMods), action: onManageMods)
                            .disabled(viewModel.isApplyingProfile)
                        Button(localization.L(L10n.Profiles.activate), action: onActivate)
                            .buttonStyle(.borderedProminent)
                            .disabled(viewModel.isApplyingProfile)
                    }
                }
                .padding(.horizontal, AppDesign.Spacing.md)
                .padding(.vertical, AppDesign.Spacing.sm)
            }
            .background(.bar)
        }
        .sheet(item: $comparison) { item in
            ProfileConfigCompareView(
                vm: viewModel,
                localization: localization,
                mod: item.mod,
                other: item.other,
                isPresented: Binding(get: { comparison != nil },
                                     set: { if !$0 { comparison = nil } })
            )
        }
        .onAppear { reload() }
        .onChange(of: profile.id) { _, _ in reload() }
        .onChange(of: viewModel.scanStore.mods.count) { _, _ in reload() }
        .onChange(of: viewModel.modProfiles) { _, _ in reload() }
        .onChange(of: viewModel.profileTranslationSummaries) { _, _ in reload() }
    }

    // MARK: - Sub-Rows

    private func missingRow(_ mod: MissingProfileMod) -> some View {
        HStack(alignment: .center, spacing: AppDesign.Spacing.sm) {
            VStack(alignment: .leading, spacing: 1) {
                Text(mod.displayName)
                    .font(.callout)
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                    .truncationMode(.middle)
                Text(mod.uniqueId)
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .truncationMode(.middle)
            }
            Spacer(minLength: AppDesign.Spacing.xs)
            if mod.isBundledWithSmapi {
                Text(localization.L(L10n.Profiles.missingBundled))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else if mod.hasBackup {
                Button(localization.L(L10n.Profiles.missingRestore)) {
                    viewModel.restoreMissingModFromBackup(uniqueId: mod.uniqueId)
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
            } else if let nexusId = mod.nexusModId, let id = Int(nexusId),
                      !viewModel.nexusDirectDownloadUnavailable {
                Button(localization.L(L10n.ModInstall.depDownload)) {
                    viewModel.downloadModFromNexus(nexusId: id)
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
                .disabled(viewModel.isDownloadingFromNexus)
            }
        }
    }

    private func gapRow(_ gap: ProfileDependencyGap) -> some View {
        HStack(alignment: .center, spacing: AppDesign.Spacing.sm) {
            VStack(alignment: .leading, spacing: 1) {
                Text(gap.displayName)
                    .font(.callout)
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                    .truncationMode(.middle)
                Text(gap.requiredBy.prefix(3).joined(separator: ", "))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            Spacer(minLength: AppDesign.Spacing.xs)
            if gap.isInstalled {
                Button(localization.L(L10n.Profiles.addToProfile)) {
                    viewModel.addModToProfile(id: profile.id, uniqueId: gap.uniqueId)
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
                .disabled(viewModel.isApplyingProfile)
            } else {
                Image(systemName: AppDesign.Status.warning.symbol)
                    .foregroundStyle(AppDesign.Color.warning)
                    .help(localization.L(L10n.Profiles.dependencyNotInstalled))
            }
        }
    }

    private func reload() {
        let current = viewModel.modProfiles.first { $0.id == profile.id } ?? profile
        missing = viewModel.missingMods(in: current)
        gaps = ProfileDiagnostics.dependencyGaps(in: current, installedMods: viewModel.scanStore.mods.flattenedMods)
        translation = viewModel.translationSummary(for: current)
        configs = ProfileConfigOverview.load(profileId: current.id, installed: viewModel.scanStore.mods.flattenedMods)
        preview = ProfileApplyPreview.make(
            applying: current,
            to: viewModel.mods,
            verdicts: viewModel.modConflictVerdicts,
            candidates: viewModel.conflictCandidates
        )
    }
}
