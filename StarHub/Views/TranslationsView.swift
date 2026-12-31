import SwiftUI

/// Mod Translations hub: unified single-page vertical sections (Worklist + Nexus
/// community translations) inside native `Form().formStyle(.grouped)`, with
/// streamlined toolbar actions and on-demand community translation sheets (MD-5).
struct TranslationsView: View {
    var viewModel: StarHubViewModel
    @ObservedObject var localization: LocalizationStore
    @Binding var currentTab: SidebarDestination
    @Environment(\.openSettings) private var openSettings

    private var store: FrenchTranslationSweepStore { viewModel.translationSweep }

    @State private var mergeStore = TranslationLotMergeStore()
    @State private var showArbitration = false
    @State private var communitySheetMod: ModItem?
    @State private var searchText = ""
    @State private var searchPresented = false

    private var trimmedQuery: String {
        searchText.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var isSearching: Bool { !trimmedQuery.isEmpty }

    private var worklistState: ModListScoping.TranslationState {
        let model = viewModel
        return .init(coverage: model.frenchCoverageByMod, stale: model.staleTranslationMods,
                     outdatedKeys: model.outdatedKeysByMod)
    }

    private typealias Row = FrenchTranslationLine
    private var rows: [Row] { viewModel.frenchTranslationLines }

    private var linkProposals: [TranslationLinkProposal] {
        let all = viewModel.translationHub.proposedLinks.values
            .sorted { $0.packFolderName < $1.packFolderName }
        guard isSearching else { return all }
        return all.filter {
            $0.packName.localizedCaseInsensitiveContains(trimmedQuery)
                || $0.packFolderName.localizedCaseInsensitiveContains(trimmedQuery)
                || $0.hostFolderName.localizedCaseInsensitiveContains(trimmedQuery)
        }
    }

    var body: some View {
        if viewModel.needsManualTranslationLanguage {
            ContentUnavailableView {
                Label(localization.L(L10n.FrTranslations.chooseLanguageTitle), systemImage: "globe")
            } description: {
                Text(localization.L(L10n.FrTranslations.chooseLanguageDesc))
            } actions: {
                Button {
                    viewModel.navigationStore.openSettings(.translationLanguage)
                    openSettings()
                } label: {
                    Label(localization.L(L10n.FrTranslations.openSettings), systemImage: "gearshape")
                }
                .buttonStyle(.borderedProminent)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(AppDesign.Color.windowBg)
            .navigationSubtitle("")
        } else {
            activeBody
        }
    }

    private var activeBody: some View {
        let all = rows
        let mods = viewModel.mods, state = worklistState
        let work = TranslationWorklist.items(in: mods, state: state)
        let untranslated = TranslationWorklist.untranslatedCount(in: mods, state: state)
        let unmeasured = TranslationWorklist.unmeasuredCount(in: mods, pass: viewModel.frenchCoverage)

        return unifiedContent(all: all, work: work, untranslated: untranslated, unmeasured: unmeasured)
            .safeAreaInset(edge: .bottom, spacing: 0) {
                activeProgressBar(unmeasured: unmeasured)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(AppDesign.Color.windowBg)
            .navigationSubtitle("\(viewModel.activeTranslationLanguageDisplayName) (\(viewModel.activeTranslationLanguage.smapiCode))")
            .searchable(text: $searchText, isPresented: $searchPresented,
                        placement: .toolbar, prompt: localization.L(L10n.Mods.searchMods))
            .background {
                Button(localization.L(L10n.Mods.searchMods)) { searchPresented = true }
                    .keyboardShortcut("f", modifiers: .command)
                    .opacity(0)
                    .accessibilityHidden(true)
            }
            .toolbar {
                ToolbarItemGroup {
                    if store.isRunning {
                        Button(localization.L(L10n.FrTranslations.cancel)) { store.cancel() }
                    } else {
                        Button {
                            store.run(all.map(\.candidate), forceAll: true) { viewModel.log($0) }
                        } label: {
                            Label(localization.L(L10n.FrTranslations.rescan), systemImage: "arrow.clockwise")
                        }
                        .disabled(all.isEmpty)
                        .help(localization.L(L10n.FrTranslations.rescanHint))
                    }

                    TranslationLotShuttleView(
                        viewModel: viewModel,
                        localization: localization,
                        mergeStore: $mergeStore,
                        onMergeReady: { showArbitration = $0 }
                    )
                }

                if #available(macOS 26.0, *) {
                    DefaultToolbarItem(kind: .search, placement: .automatic)
                }
            }
            .sheet(isPresented: $showArbitration) {
                TranslationArbitrationSheet(store: mergeStore, viewModel: viewModel,
                                            localization: localization,
                                            freshRows: { mod in
                                                await viewModel.translationDiff(for: mod)
                                            },
                                            onWrote: { _ in },
                                            onClose: {
                                                showArbitration = false
                                                mergeStore.reset()
                                            })
            }
            .sheet(item: $communitySheetMod) { mod in
                ModCommunityTranslationSheet(vm: viewModel, localization: localization, mod: mod)
            }
    }

    // MARK: - Unified Single-Page Content

    @ViewBuilder
    private func unifiedContent(all: [Row],
                                work: [TranslationWorkItem],
                                untranslated: Int,
                                unmeasured: Int) -> some View {
        let filteredWork = isSearching
            ? work.filter {
                $0.name.localizedCaseInsensitiveContains(trimmedQuery)
                    || $0.folderName.localizedCaseInsensitiveContains(trimmedQuery)
            }
            : work

        let filteredNexus = isSearching
            ? all.filter {
                $0.candidate.name.localizedCaseInsensitiveContains(trimmedQuery)
                    || $0.mod.folderName.localizedCaseInsensitiveContains(trimmedQuery)
            }
            : all
        let groups = self.groups(filteredNexus)
        let hasNexusRows = groups.contains { !$0.rows.isEmpty }
        let hasDismissed = !isSearching && !viewModel.translationSweep.verdicts.dismissals.isEmpty
        let isNeverSearched = !all.isEmpty && all.allSatisfy { $0.status == .notSearched }
        let hasTopContent = !filteredWork.isEmpty || !linkProposals.isEmpty || store.stopReason != nil

        if isSearching && filteredWork.isEmpty && !hasNexusRows && linkProposals.isEmpty {
            searchEmptyState
        } else if !isSearching && work.isEmpty && unmeasured == 0 && all.isEmpty && linkProposals.isEmpty {
            ContentUnavailableView {
                Label(localization.L(L10n.FrTranslations.worklistEmpty), systemImage: "checkmark.circle")
            } description: {
                Text(localization.L(L10n.FrTranslations.subtitle))
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else if !isSearching && !hasTopContent && isNeverSearched && !store.isRunning && !hasDismissed {
            ContentUnavailableView {
                Label(localization.L(L10n.FrTranslations.worklistSearchNexus), systemImage: "globe")
            } description: {
                VStack(spacing: AppDesign.Spacing.xs) {
                    if untranslated > 0 {
                        Text(String(format: localization.L(L10n.FrTranslations.worklistUntranslated),
                                    untranslated, viewModel.activeTranslationLanguageDisplayName))
                    }
                    Text(String(format: localization.L(L10n.FrTranslations.never), all.count))
                }
            } actions: {
                Button {
                    store.run(all.map(\.candidate)) { viewModel.log($0) }
                } label: {
                    Label(localization.L(L10n.FrTranslations.worklistSearchNexus), systemImage: "globe")
                }
                .buttonStyle(.borderedProminent)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            Form {
                if let reason = store.stopReason {
                    Section {
                        if reason == .noApiKey {
                            NexusAccessNote(message: stopText(reason), navigation: viewModel.navigationStore,
                                            localization: localization)
                        } else {
                            Label(stopText(reason), systemImage: "exclamationmark.triangle.fill")
                                .font(AppDesign.Font.footnote)
                                .foregroundStyle(reason == .cancelled ? Color.secondary : AppDesign.Color.warning)
                        }
                    }
                }

                if !linkProposals.isEmpty {
                    linkProposalsSection
                }

                // Section 1: Local Translation Worklist
                FrenchTranslationsWorklist(localization: localization,
                                           items: filteredWork,
                                           openTranslation: { openTranslation($0) },
                                           openModDetail: { openMod($0) })

                // Section 2: Nexus Community Translations
                if !isSearching && isNeverSearched && !store.isRunning && !hasDismissed {
                    Section {
                        HStack(spacing: AppDesign.Spacing.md) {
                            Image(systemName: "globe")
                                .foregroundStyle(.tint)
                                .frame(width: 20, alignment: .center)
                            VStack(alignment: .leading, spacing: 2) {
                                if untranslated > 0 {
                                    Text(String(format: localization.L(L10n.FrTranslations.worklistUntranslated),
                                                untranslated, viewModel.activeTranslationLanguageDisplayName))
                                        .font(.body.weight(.medium))
                                }
                                Text(String(format: localization.L(L10n.FrTranslations.never), all.count))
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer(minLength: AppDesign.Spacing.sm)
                            Button {
                                store.run(all.map(\.candidate)) { viewModel.log($0) }
                            } label: {
                                Label(localization.L(L10n.FrTranslations.worklistSearchNexus), systemImage: "globe")
                            }
                            .buttonStyle(.borderedProminent)
                            .controlSize(.small)
                        }
                        .padding(.vertical, 2)
                    } header: {
                        Text(localization.L(L10n.FrTranslations.segmentNexusShort))
                            .foregroundStyle(.primary)
                    }
                } else {
                    ForEach(groups, id: \.key) { group in
                        if !group.rows.isEmpty {
                            FrenchTranslationSection(title: String(format: localization.L(group.key), group.rows.count),
                                                     style: FrenchTranslationsOverview.style(for: group.key),
                                                     startsOpen: isSearching ? true : group.open) {
                                ForEach(group.rows) { row in
                                    FrenchTranslationRow(viewModel: viewModel,
                                                         localization: localization,
                                                         mod: row.mod,
                                                         candidate: row.candidate,
                                                         status: row.status,
                                                         openCommunity: { openCommunitySheet(for: row.mod) },
                                                         openMod: { openMod(row.mod.folderName) },
                                                         openTranslation: { openTranslation(row.mod.folderName) })
                                }
                            }
                            .id(group.key)
                        }
                    }

                    if hasDismissed {
                        DismissedTranslationHits(viewModel: viewModel, localization: localization)
                    }
                }
            }
            .formStyle(.grouped)
            .scrollContentBackground(.hidden)
        }
    }

    // MARK: - Shared Sections & Active Progress Bar (Hidden When Idle)

    private var linkProposalsSection: some View {
        Section {
            ForEach(linkProposals, id: \.packFolderName) { proposal in
                TranslationLinkProposalCard(vm: viewModel,
                                            localization: localization,
                                            proposal: proposal)
            }
        } header: {
            Text(String(format: localization.L(L10n.Mods.translationLinkCounter), linkProposals.count))
                .foregroundStyle(.primary)
        }
    }

    private var searchEmptyState: some View {
        ContentUnavailableView {
            Label(localization.L(L10n.Discovery.noMatch), systemImage: "magnifyingglass")
        } actions: {
            Button(localization.L(L10n.Discovery.clearSearch)) {
                withMotion(.snappy) { searchText = "" }
            }
            .buttonStyle(.bordered)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    @ViewBuilder
    private func activeProgressBar(unmeasured: Int) -> some View {
        if store.isRunning {
            VStack(spacing: 0) {
                Divider()
                HStack(spacing: AppDesign.Spacing.sm) {
                    Spacer(minLength: 0)
                    ProgressView(value: Double(store.done), total: Double(max(store.total, 1)))
                        .frame(width: 140)
                    let progress = String(format: localization.L(L10n.FrTranslations.progress),
                                          store.done, store.total, store.currentNames.joined(separator: " · "))
                    Text(progress)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .truncationMode(.middle)
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, AppDesign.Spacing.xl)
                .padding(.vertical, 6)
            }
            .background(.bar)
        } else if unmeasured > 0 {
            VStack(spacing: 0) {
                Divider()
                HStack(spacing: AppDesign.Spacing.sm) {
                    Spacer(minLength: 0)
                    ProgressView().controlSize(.mini)
                    Text(String(format: localization.L(L10n.FrTranslations.worklistMeasuring), unmeasured))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, AppDesign.Spacing.xl)
                .padding(.vertical, 6)
            }
            .background(.bar)
        }
    }

    // MARK: - Helpers

    private func stopText(_ reason: FrenchTranslationSweepStore.StopReason) -> String {
        switch reason {
        case .noApiKey:    return localization.L(L10n.FrTranslations.stopNoKey)
        case .rateLimited: return localization.L(L10n.FrTranslations.stopRateLimit)
        case .cancelled:   return localization.L(L10n.FrTranslations.stopCancelled)
        }
    }

    private func groups(_ all: [Row]) -> [(key: String, rows: [Row], open: Bool)] {
        [
            (L10n.FrTranslations.sectionUpdates, all.filter { if case .updateAvailable = $0.status { return true }; return false }, true),
            (L10n.FrTranslations.sectionAvailable, all.filter { if case .available = $0.status { return true }; return false }, true),
            (L10n.FrTranslations.sectionFailed, all.filter { $0.status == .failed }, true),
            (L10n.FrTranslations.sectionUnverified, all.filter { $0.status == .installedUnverified }, false),
            (L10n.FrTranslations.sectionInstalled, all.filter { $0.status == .installed }, false),
            (L10n.FrTranslations.sectionNone, all.filter { $0.status == .nothingFound }, false),
            (L10n.FrTranslations.sectionNotSearched, all.filter { $0.status == .notSearched }, false),
        ]
    }

    private func openCommunitySheet(for mod: ModItem) {
        communitySheetMod = mod
        if viewModel.hasNexusApiKey,
           !viewModel.searchingTranslations.contains(mod.folderName),
           viewModel.translationHits[mod.folderName] == nil,
           viewModel.translationSweep.entry(for: mod.folderName) == nil {
            viewModel.searchTranslations(for: mod)
        }
    }

    private func openMod(_ folderName: String) {
        viewModel.navigationStore.openModDetail(folderName: folderName, door: .listRow)
    }

    private func openTranslation(_ folderName: String) {
        viewModel.navigationStore.openModTranslation(folderName: folderName, returnTo: .frenchTranslations)
    }
}
