import SwiftUI

/// Full-page single-mod Translation Editor following Apple HIG (Xcode String
/// Catalog + native macOS `.inspector` workbench, MD-13):
/// - Toolbar `.searchable` + filter menu + section index + `…` batch/Nexus menu
///   + `sidebar.trailing` inspector toggle
/// - High-performance virtualized `LazyVStack` table (handles 11,000+ keys)
/// - Native right `.inspector` for continuous inline-free editing without modals
/// - Native bottom `.bar` status bar with compact progress indicator
struct TranslationDiffView: View {
    var vm: StarHubViewModel
    @ObservedObject var localization: LocalizationStore
    let mod: ModItem
    var isTopLevel: Bool = true

    typealias DiffFilter = TranslationCoverage.DiffFilter

    @State private var rows: [TranslationCoverage.DiffRow] = []
    @State private var isLoading = true
    @State private var filter: DiffFilter?
    @State private var searchText = ""
    @State private var searchPresented = false
    @State private var reviewNeededIDs: Set<String> = []
    @State private var isShowingBatch = false
    @State private var mergeStore = TranslationLotMergeStore()
    @State private var showArbitration = false
    @State private var allGroups: [TranslationCoverage.DiffGroup] = []
    @State private var filterSummary = FilterSummary()
    @State private var groups: [TranslationCoverage.DiffGroup] = []
    @State private var collapsed: Set<String> = []
    @State private var isShowingSectionIndex = false
    @State private var scrollTarget: String?
    @State private var staleness: TranslationFreshness.Staleness?
    @State private var selectedRowID: String?
    @State private var showInspector = true
    @State private var showCommunitySheet = false
    @State private var backupTranslation: TranslationBackupFinder.Found?
    @State private var unloadableLocaleFiles: [I18nLocaleResolver.UnloadableLocaleFile] = []

    private var shownRows: [TranslationCoverage.DiffRow] {
        groups.flatMap(\.rows)
    }

    private var selectedRow: TranslationCoverage.DiffRow? {
        guard let selectedRowID else { return nil }
        return rows.first { $0.id == selectedRowID }
    }

    private var hasUndeclaredTranslation: Bool {
        isTopLevel && vm.translation(for: mod) == nil && vm.hasUndeclaredFrenchTranslation(for: mod)
    }

    private var hasCommunityUpdate: Bool {
        isTopLevel && vm.translationUpdateAvailable(for: mod) != nil
    }

    private var hasTopNotices: Bool {
        hasUndeclaredTranslation || hasCommunityUpdate || backupTranslation != nil || !unloadableLocaleFiles.isEmpty
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if isLoading {
                VStack(spacing: AppDesign.Spacing.sm) {
                    ProgressView().controlSize(.regular)
                    Text(localization.L(L10n.Mods.diffLoading))
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if rows.isEmpty {
                ContentUnavailableView {
                    Label(localization.L(L10n.Mods.diffNone), systemImage: "character.book.closed")
                } actions: {
                    if isTopLevel {
                        Button {
                            openCommunityTranslations(autoSearch: true)
                        } label: {
                            Label(localization.L(L10n.FrTranslations.worklistSearchNexus), systemImage: "globe")
                        }
                        .buttonStyle(.borderedProminent)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                if hasTopNotices {
                    topNoticesBar
                    Divider()
                }
                columnHeader
                Divider()
                table
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                statusBar
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(AppDesign.Color.windowBg)
        .searchable(text: $searchText, isPresented: $searchPresented,
                    placement: .toolbar, prompt: localization.L(L10n.Mods.diffSearch))
        .background {
            Button(localization.L(L10n.Mods.diffSearch)) { searchPresented = true }
                .keyboardShortcut("f", modifiers: .command)
                .opacity(0)
                .accessibilityHidden(true)
        }
        .inspector(isPresented: $showInspector) {
            inspectorContent
                .inspectorColumnWidth(min: 300, ideal: 360, max: 460)
        }
        .toolbar {
            toolbarContent
        }
        .sheet(isPresented: $isShowingBatch) {
            TranslationBatchView(
                vm: vm,
                localization: localization,
                mod: mod,
                locale: vm.activeTranslationLanguage.smapiCode,
                rows: rows,
                onClose: {
                    isShowingBatch = false
                    filter = .reviewNeeded
                    reloadRows()
                })
        }
        .sheet(isPresented: $showArbitration) {
            TranslationArbitrationSheet(
                store: mergeStore,
                viewModel: vm,
                localization: localization,
                freshRows: { fresh in
                    await vm.translationDiff(for: fresh)
                },
                onWrote: { written in
                    if written > 0 { filter = .reviewNeeded }
                    reloadRows()
                },
                onClose: { showArbitration = false })
        }
        .sheet(isPresented: $showCommunitySheet) {
            ModCommunityTranslationSheet(vm: vm, localization: localization, mod: mod)
        }
        .task {
            if let pending = vm.navigationStore.pendingTranslationDiffFilter {
                filter = pending
                vm.navigationStore.pendingTranslationDiffFilter = nil
            }
            rows = await vm.translationDiff(for: mod)
            staleness = await vm.translationStaleness(for: mod)
            reviewNeededIDs = await vm.reviewNeededRowIDs(for: mod)
            unloadableLocaleFiles = await vm.unloadableLocaleFiles(for: mod)
            if !vm.activeTranslationLanguage.matchesModLanguages(mod.languages) {
                backupTranslation = await vm.backupTranslation(for: mod)
            }
            allGroups = TranslationCoverage.diffGroups(rows: rows)
            rebuildGroups()
            isLoading = false
            await vm.refreshGlossaryIfSourcesChanged()
        }
        .onChange(of: filter) { _, _ in rebuildGroups() }
        .onChange(of: searchText) { _, _ in rebuildGroups() }
    }

    // MARK: - Toolbar

    @ToolbarContentBuilder
    private var toolbarContent: some ToolbarContent {
        ToolbarItemGroup {
            if !rows.isEmpty {
                filterMenu
            }

            if hasSections {
                Button {
                    isShowingSectionIndex = true
                } label: {
                    Label(localization.L(L10n.Mods.diffSections), systemImage: "list.bullet.indent")
                }
                .help("\(localization.L(L10n.Mods.diffSections)) (\(groups.count))")
                .popover(isPresented: $isShowingSectionIndex, arrowEdge: .bottom) {
                    TranslationSectionIndexView(
                        groups: groups,
                        searchPlaceholder: localization.L(L10n.Mods.diffSectionsSearch),
                        noMatchLabel: localization.L(L10n.Mods.diffSectionsNoMatch),
                        untitledLabel: localization.L(L10n.Mods.diffSectionUntitled),
                        orphanLabel: localization.L(L10n.Mods.diffStateOrphan)
                    ) { group in
                        isShowingSectionIndex = false
                        collapsed.remove(group.id)
                        scrollTarget = group.id
                    }
                }
            }

            if allGroups.count > 1 && fileHasTitledSections {
                let title = localization.L(collapsed.isEmpty ? L10n.Mods.diffCollapseAll : L10n.Mods.diffExpandAll)
                Button {
                    collapsed = collapsed.isEmpty ? Set(allGroups.map(\.id)) : []
                } label: {
                    Label(title, systemImage: collapsed.isEmpty
                          ? "rectangle.compress.vertical"
                          : "rectangle.expand.vertical")
                }
                .help(title)
            }

            Menu {
                if vm.isTranslationAssistAvailable && filterSummary.hasBatchWork {
                    Button {
                        isShowingBatch = true
                    } label: {
                        Label(localization.L(L10n.Mods.translationBatchButton), systemImage: "wand.and.rays")
                    }
                }

                if filterSummary.hasBatchWork {
                    Button {
                        exportTranslationLot()
                    } label: {
                        Label(localization.L(L10n.Mods.translationLotExport), systemImage: "square.and.arrow.up")
                    }
                }

                Button {
                    importTranslationLot()
                } label: {
                    Label(localization.L(L10n.Mods.translationLotImport), systemImage: "square.and.arrow.down")
                }

                if isTopLevel {
                    Divider()
                    Button {
                        openCommunityTranslations(autoSearch: true)
                    } label: {
                        Label(localization.L(L10n.FrTranslations.worklistSearchNexus), systemImage: "globe")
                    }
                    .disabled(vm.searchingTranslations.contains(mod.folderName))
                }
            } label: {
                Label(localization.L(L10n.Mods.translationSection), systemImage: "ellipsis.circle")
            }
            .help(localization.L(L10n.Mods.translationSection))
            .disabled(rows.isEmpty && !isTopLevel)

            Button {
                showInspector.toggle()
            } label: {
                Label(localization.L(L10n.Mods.translationEditorTarget), systemImage: "sidebar.trailing")
            }
            .help(localization.L(L10n.Mods.translationEditorTarget))
        }

        if #available(macOS 26.0, *) {
            DefaultToolbarItem(kind: .search, placement: .automatic)
        }
    }

    private var filterMenu: some View {
        let counts = filterSummary.counts
        let reviewCount = filterSummary.reviewCount
        return Menu {
            Button {
                filter = nil
            } label: {
                HStack {
                    Text("\(localization.L(L10n.Mods.diffStateAll)) (\(rows.count))")
                    if filter == nil { Image(systemName: "checkmark") }
                }
            }

            Divider()

            ForEach(TranslationCoverage.DiffRow.State.allCases, id: \.self) { state in
                if let count = counts[state], count > 0 {
                    Button {
                        filter = (filter == .state(state)) ? nil : .state(state)
                    } label: {
                        Label("\(label(for: state)) (\(count))", systemImage: DiffStateStyle.glyph(state))
                    }
                }
            }

            if reviewCount > 0 {
                Divider()
                Button {
                    filter = (filter == .reviewNeeded) ? nil : .reviewNeeded
                } label: {
                    Label("\(localization.L(L10n.Mods.translationReviewNeeded)) (\(reviewCount))",
                          systemImage: "text.magnifyingglass")
                }
            }
        } label: {
            Label(
                currentFilterLabel,
                systemImage: filter == nil
                    ? "line.3.horizontal.decrease.circle"
                    : "line.3.horizontal.decrease.circle.fill"
            )
            .foregroundStyle(filter == nil ? Color.primary : Color.accentColor)
        }
        .help(currentFilterLabel)
    }

    private var currentFilterLabel: String {
        switch filter {
        case nil:
            return localization.L(L10n.Mods.diffStateAll)
        case .state(let state):
            return label(for: state)
        case .reviewNeeded:
            return localization.L(L10n.Mods.translationReviewNeeded)
        }
    }

    // MARK: - On-Demand Top Notices (Compact Single-Line Strips)

    private var topNoticesBar: some View {
        VStack(alignment: .leading, spacing: AppDesign.Spacing.sm) {
            if hasCommunityUpdate {
                HStack(spacing: AppDesign.Spacing.md) {
                    Image(systemName: "arrow.down.circle.fill")
                        .font(.title3)
                        .foregroundStyle(Color.accentColor)
                    Text(localization.L(L10n.Mods.translationUpdateAvailable))
                        .font(.callout.weight(.medium))
                        .foregroundStyle(.primary)
                        .lineLimit(1)
                    Spacer(minLength: AppDesign.Spacing.sm)
                    Button(localization.L(L10n.Mods.translationUpdate)) {
                        openCommunityTranslations(autoSearch: false)
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.small)
                }
            } else if hasUndeclaredTranslation {
                HStack(spacing: AppDesign.Spacing.md) {
                    Image(systemName: "questionmark.circle.fill")
                        .font(.title3)
                        .foregroundStyle(.orange)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(localization.L(L10n.Mods.translationUndeclared))
                            .font(.callout.weight(.medium))
                            .foregroundStyle(.primary)
                        Text(String(format: localization.L(L10n.Mods.translationUndeclaredHint),
                                    vm.activeTranslationLanguage.smapiCode))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(2)
                    }
                    Spacer(minLength: AppDesign.Spacing.sm)
                    Button(localization.L(L10n.Mods.translationDeclare)) {
                        openCommunityTranslations(autoSearch: false)
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                }
            }

            ForEach(Array(unloadableLocaleFiles.enumerated()), id: \.offset) { _, file in
                if let expected = file.expectedName {
                    TranslationNote(String(format: localization.L(L10n.Mods.translationUnloadableExpected),
                                           file.fileName, expected),
                                    icon: AppDesign.Status.warning.symbol, color: .secondary)
                } else {
                    TranslationNote(String(format: localization.L(L10n.Mods.translationUnloadableUnknown),
                                           file.fileName),
                                    icon: AppDesign.Status.warning.symbol, color: .secondary)
                }
            }

            if let backup = backupTranslation {
                TranslationNote(String(format: localization.L(L10n.Mods.translationInBackup),
                                       backup.modifiedAt.formatted(date: .abbreviated, time: .omitted)),
                                icon: "clock.arrow.circlepath", color: AppDesign.Color.warning,
                                link: localization.L(L10n.Recovery.openFromDetail)) {
                    vm.navigationStore.editingModTranslation = nil
                    vm.navigationStore.openRecoverableFiles(for: mod.folderName)
                }
            }
        }
        .padding(.horizontal, AppDesign.Spacing.lg)
        .padding(.vertical, 10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.bar)
    }

    private func openCommunityTranslations(autoSearch: Bool) {
        showCommunitySheet = true
        if autoSearch,
           vm.hasNexusApiKey,
           !vm.searchingTranslations.contains(mod.folderName),
           vm.translationHits[mod.folderName] == nil {
            vm.searchTranslations(for: mod)
        }
    }

    // MARK: - Right Inspector

    @ViewBuilder
    private var inspectorContent: some View {
        if let row = selectedRow {
            let shown = shownRows
            let here = shown.firstIndex { $0.id == row.id }
            TranslationEditorView(
                viewModel: vm,
                localization: localization,
                mod: mod,
                locale: vm.activeTranslationLanguage.smapiCode,
                row: row,
                previous: here.flatMap { $0 > 0 ? shown[$0 - 1] : nil },
                next: here.flatMap { $0 + 1 < shown.count ? shown[$0 + 1] : nil },
                onNavigate: { target in
                    selectedRowID = target.id
                    scrollTarget = target.id
                },
                onSaved: {
                    reloadRows()
                }
            )
        } else {
            ContentUnavailableView {
                Label(localization.L(L10n.Mods.translationEditorTarget), systemImage: "square.and.pencil")
            } description: {
                Text(localization.L(L10n.Mods.diffSelectRowHint))
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    // MARK: - Table

    private var table: some View {
        Group {
            if groups.isEmpty {
                ContentUnavailableView {
                    Label(localization.L(L10n.Mods.diffNoMatch), systemImage: "magnifyingglass")
                } actions: {
                    Button(localization.L(L10n.Mods.diffClearFilters)) {
                        searchText = ""
                        filter = nil
                    }
                    .buttonStyle(.bordered)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollViewReader { proxy in
                    ScrollView {
                        LazyVStack(alignment: .leading, spacing: 0, pinnedViews: [.sectionHeaders]) {
                            ForEach(groups) { group in
                                Section {
                                    if !collapsed.contains(group.id) {
                                        ForEach(group.rows) { row in
                                            let isSelected = selectedRowID == row.id
                                            DiffRowView(
                                                row: row,
                                                emptyPlaceholder: localization.L(L10n.Mods.diffEmptyValue),
                                                previousEnglishLabel: localization.L(L10n.Mods.diffPreviousEnglish),
                                                needsReview: reviewNeededIDs.contains(row.id),
                                                reviewLabel: localization.L(L10n.Mods.translationReviewNeeded),
                                                isSelected: isSelected
                                            )
                                            .padding(.horizontal, AppDesign.Spacing.md)
                                            .background {
                                                if isSelected {
                                                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                                                        .fill(Color.accentColor)
                                                }
                                            }
                                            .padding(.horizontal, 6)
                                            .padding(.vertical, 1)
                                            .contentShape(Rectangle())
                                            .onTapGesture {
                                                selectedRowID = row.id
                                            }
                                            .onTapGesture(count: 2) {
                                                selectedRowID = row.id
                                                showInspector = true
                                            }
                                            .id(row.id)
                                            Divider()
                                        }
                                    }
                                } header: {
                                    if fileHasTitledSections {
                                        sectionHeader(group).id(group.id)
                                    }
                                }
                            }
                        }
                    }
                    .onChange(of: scrollTarget) { _, target in
                        guard let target else { return }
                        withMotion { proxy.scrollTo(target, anchor: .center) }
                        scrollTarget = nil
                    }
                }
            }
        }
    }

    private var columnHeader: some View {
        HStack(alignment: .firstTextBaseline, spacing: DiffMetrics.spacing) {
            Color.clear.frame(width: DiffMetrics.glyphWidth, height: 1)
            Text(localization.L(L10n.Mods.diffColKey))
                .frame(width: DiffMetrics.keyWidth, alignment: .leading)
            Text(localization.L(L10n.Mods.diffColEnglish))
                .frame(maxWidth: .infinity, alignment: .leading)
            Text(localization.L(L10n.Mods.diffColFrench))
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .font(.caption.weight(.semibold))
        .foregroundStyle(.secondary)
        .padding(.horizontal, AppDesign.Spacing.lg)
        .padding(.vertical, 6)
        .background(.bar)
    }

    private func sectionHeader(_ group: TranslationCoverage.DiffGroup) -> some View {
        let isCollapsed = collapsed.contains(group.id)
        return HStack(spacing: 6) {
            Image(systemName: isCollapsed ? "chevron.right" : "chevron.down")
                .font(.caption2.weight(.semibold))
                .foregroundStyle(.secondary)
            Text(title(of: group))
                .font(.caption.weight(.semibold))
                .foregroundStyle(.primary)
                .lineLimit(1)
                .help(group.firstKey)
            Spacer(minLength: 8)
            RemainderBadges(group: group)
        }
        .padding(.horizontal, AppDesign.Spacing.lg)
        .padding(.vertical, 6)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(nsColor: .controlBackgroundColor))
        .overlay(alignment: .bottom) { Divider() }
        .contentShape(Rectangle())
        .onTapGesture {
            if isCollapsed { collapsed.remove(group.id) } else { collapsed.insert(group.id) }
        }
    }

    // MARK: - Bottom Status Bar

    private var statusBar: some View {
        let translatedCount = filterSummary.counts[.translated] ?? 0
        let totalCount = rows.count
        let percent = totalCount > 0 ? Int((Double(translatedCount) / Double(totalCount) * 100).rounded()) : 0
        let visibleCount = shownRows.count
        let isFiltered = filter != nil || !searchText.trimmingCharacters(in: .whitespaces).isEmpty

        return VStack(spacing: 0) {
            Divider()
            HStack(spacing: AppDesign.Spacing.sm) {
                Spacer(minLength: 0)
                Text(String(format: localization.L(L10n.Mods.diffStatusSummary),
                            Int64(translatedCount), Int64(totalCount), Int64(percent)))
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)

                if isFiltered {
                    Text("·")
                        .foregroundStyle(.tertiary)
                    Text("\(visibleCount) / \(totalCount)")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.secondary)
                    Button(localization.L(L10n.Mods.diffClearFilters)) {
                        filter = nil
                        searchText = ""
                    }
                    .buttonStyle(.link)
                    .font(.caption)
                }
                Spacer(minLength: 0)
            }
            .padding(.horizontal, AppDesign.Spacing.lg)
            .padding(.vertical, 6)
        }
        .background(.bar)
    }

    // MARK: - Lot JSON

    private func exportTranslationLot() {
        Task {
            let data: Data
            switch await vm.exportTranslationLot(mod: mod, locale: vm.activeTranslationLanguage.smapiCode, rows: rows) {
            case .nothingToTranslate:
                vm.showModal(message: localization.L(L10n.Mods.translationLotNothing))
                return
            case .failed:
                vm.showModal(message: localization.L(L10n.Mods.translationLotExportFailed))
                return
            case .data(let encoded):
                data = encoded
            }
            let panel = NSSavePanel()
            panel.title = localization.L(L10n.Mods.translationLotExport)
            panel.allowedContentTypes = [.json]
            panel.nameFieldStringValue = "\(mod.folderName)-\(vm.activeTranslationLanguage.smapiCode)-lot.json"
            guard panel.runModal() == .OK, let url = panel.url else { return }
            do {
                try data.write(to: url)
            } catch {
                vm.log("Lot non écrit pour \(mod.name) : \(error)", level: .warning)
                vm.showModal(message: error.localizedDescription)
            }
        }
    }

    private func reloadRows() {
        Task {
            rows = await vm.translationDiff(for: mod)
            staleness = await vm.translationStaleness(for: mod)
            reviewNeededIDs = await vm.reviewNeededRowIDs(for: mod)
            allGroups = TranslationCoverage.diffGroups(rows: rows)
            rebuildGroups()
        }
    }

    private func importTranslationLot() {
        let panel = NSOpenPanel()
        panel.title = localization.L(L10n.Mods.translationLotImport)
        panel.allowedContentTypes = [.json]
        panel.allowsMultipleSelection = false
        guard panel.runModal() == .OK, let url = panel.url else { return }
        let data: Data
        do {
            data = try Data(contentsOf: url)
        } catch {
            vm.showModal(message: localization.L(L10n.Mods.translationLotUnreadable))
            return
        }
        Task {
            let fresh = await vm.translationDiff(for: mod)
            rows = fresh
            let ready = await mergeStore.prepare(entries: [(mod, data, fresh)])
            if ready { showArbitration = true }
            else { vm.showModal(message: localization.L(L10n.Mods.translationLotMergeNothingNew)) }
        }
    }

    // MARK: - Helpers

    private func title(of group: TranslationCoverage.DiffGroup) -> String {
        group.displayTitle(fallback: localization.L(L10n.Mods.diffSectionUntitled),
                           orphan: localization.L(L10n.Mods.diffStateOrphan))
    }

    private var fileHasTitledSections: Bool {
        allGroups.contains { $0.title != nil }
    }

    private var hasSections: Bool {
        groups.contains { $0.title != nil }
    }

    private func matches(_ row: TranslationCoverage.DiffRow, query: String) -> Bool {
        switch filter {
        case .state(let state) where row.state != state: return false
        case .reviewNeeded where !reviewNeededIDs.contains(row.id): return false
        default: break
        }
        guard !query.isEmpty else { return true }
        return row.key.lowercased().contains(query)
            || row.english.lowercased().contains(query)
            || row.french.lowercased().contains(query)
    }

    private func rebuildGroups() {
        let query = searchText.trimmingCharacters(in: .whitespaces).lowercased()
        groups = allGroups.compactMap { group in group.filtered { matches($0, query: query) } }
        filterSummary = FilterSummary(rows: rows, reviewNeededIDs: reviewNeededIDs)
    }

    private struct FilterSummary {
        var counts: [TranslationCoverage.DiffRow.State: Int] = [:]
        var reviewCount = 0
        var hasBatchWork = false

        init() {}

        init(rows: [TranslationCoverage.DiffRow], reviewNeededIDs: Set<String>) {
            counts = Dictionary(grouping: rows, by: \.state).mapValues(\.count)
            reviewCount = rows.filter { reviewNeededIDs.contains($0.id) }.count
            hasBatchWork = !TranslationBatchPlanner.eligibleRows(rows).isEmpty
        }
    }

    private func label(for state: TranslationCoverage.DiffRow.State) -> String {
        let key: String
        switch state {
        case .translated:        key = L10n.Mods.diffStateTranslated
        case .missing:           key = L10n.Mods.diffStateMissing
        case .empty:             key = L10n.Mods.diffStateEmpty
        case .identicalToSource: key = L10n.Mods.diffStateIdentical
        case .orphan:            key = L10n.Mods.diffStateOrphan
        case .outdated:          key = L10n.Mods.diffStateOutdated
        }
        return localization.L(key)
    }
}

/// Visual vocabulary for diff row states (shared across filters, headers, rows, and index).
enum DiffStateStyle {
    static func glyph(_ state: TranslationCoverage.DiffRow.State) -> String {
        switch state {
        case .translated:        return AppDesign.Status.ok.symbol
        case .missing:           return "text.badge.minus"
        case .empty:             return "exclamationmark.triangle.fill"
        case .identicalToSource: return "equal.circle"
        case .orphan:            return "questionmark.circle"
        case .outdated:          return "clock.badge.exclamationmark"
        }
    }

    static func tint(_ state: TranslationCoverage.DiffRow.State) -> Color {
        switch state {
        case .translated:
            return AppDesign.Color.success
        case .empty:
            return .orange
        case .missing, .identicalToSource, .orphan:
            return .secondary
        case .outdated:
            return Color(red: 0.55, green: 0.35, blue: 0.75)
        }
    }
}

/// Remaining work summary badges (empty, outdated, missing) for section headers and index.
struct RemainderBadges: View {
    let group: TranslationCoverage.DiffGroup
    var spacing: CGFloat = 8

    var body: some View {
        HStack(spacing: spacing) {
            ForEach([TranslationCoverage.DiffRow.State.empty, .outdated, .missing], id: \.self) { state in
                let count = group.remaining(state)
                if count > 0 {
                    HStack(spacing: 3) {
                        Image(systemName: DiffStateStyle.glyph(state)).font(AppDesign.Font.iconXXS)
                        Text("\(count)")
                            .font(AppDesign.Font.iconXS(.semibold).monospacedDigit())
                    }
                    .foregroundStyle(DiffStateStyle.tint(state))
                }
            }
        }
    }
}

private enum DiffMetrics {
    static let spacing: CGFloat = 10
    static let glyphWidth: CGFloat = 14
    static let keyWidth: CGFloat = 160
}

private struct DiffRowView: View {
    let row: TranslationCoverage.DiffRow
    let emptyPlaceholder: String
    let previousEnglishLabel: String
    let needsReview: Bool
    let reviewLabel: String
    let isSelected: Bool

    var body: some View {
        HStack(alignment: .top, spacing: DiffMetrics.spacing) {
            Group {
                if row.state != .missing {
                    Image(systemName: DiffStateStyle.glyph(row.state))
                        .font(AppDesign.Font.iconXS)
                        .foregroundStyle(isSelected ? Color.white : DiffStateStyle.tint(row.state))
                } else {
                    Color.clear.frame(height: 1)
                }
            }
            .frame(width: DiffMetrics.glyphWidth)

            HStack(alignment: .firstTextBaseline, spacing: 3) {
                Text(row.key)
                    .font(AppDesign.Font.monoIconXS)
                    .foregroundStyle(isSelected ? Color.white.opacity(0.9) : Color.secondary)
                if needsReview {
                    Image(systemName: "text.magnifyingglass")
                        .font(AppDesign.Font.iconXXS)
                        .foregroundStyle(isSelected ? Color.white : Color.orange)
                        .frame(width: 16, height: 16, alignment: .bottom)
                        .contentShape(.rect)
                        .help(reviewLabel)
                        .accessibilityLabel(reviewLabel)
                }
            }
            .frame(width: DiffMetrics.keyWidth, alignment: .leading)

            VStack(alignment: .leading, spacing: 2) {
                tokenised(row.english)
                if let previous = row.previousEnglish {
                    Text(String(format: previousEnglishLabel, previous))
                        .font(AppDesign.Font.iconXS)
                        .strikethrough()
                        .foregroundStyle(isSelected ? Color.white.opacity(0.75) : Color.secondary)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            frenchColumn
        }
        .padding(.vertical, 5)
        .fixedSize(horizontal: false, vertical: true)
    }

    @ViewBuilder
    private var frenchColumn: some View {
        if row.state == .empty {
            Text(emptyPlaceholder)
                .font(AppDesign.Font.footnote.italic())
                .foregroundStyle(isSelected ? Color.white.opacity(0.85) : DiffStateStyle.tint(.empty))
                .frame(maxWidth: .infinity, alignment: .leading)
        } else {
            tokenised(row.french)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private func tokenised(_ value: String) -> Text {
        TranslationTokens.split(value).reduce(Text("")) { accumulated, segment in
            let piece = segment.isCode
                ? Text(segment.text)
                    .font(AppDesign.Font.monoIconXS)
                    .foregroundStyle(isSelected ? Color.white.opacity(0.9) : Color.purple)
                : Text(segment.text)
                    .font(AppDesign.Font.footnote)
                    .foregroundStyle(isSelected ? Color.white : Color.primary)
            return accumulated + piece
        }
    }
}

/// On-demand native macOS sheet for managing a mod's Nexus community
/// translations (status, manual declaration, and search candidates) following
/// macOS Sheet HIG (separate grouped sections + bottom-left refresh / bottom-right close).
struct ModCommunityTranslationSheet: View {
    var vm: StarHubViewModel
    @ObservedObject var localization: LocalizationStore
    let mod: ModItem
    @Environment(\.dismiss) private var dismiss

    @State private var showDeclareSheet = false
    @State private var declareModId = ""
    @State private var declareName = ""
    @State private var declareVersion = ""

    private var installed: InstalledTranslation? { vm.translation(for: mod) }
    private var declared: DeclaredTranslation? { vm.declaredTranslation(for: mod) }
    private var isSearching: Bool { vm.searchingTranslations.contains(mod.folderName) }
    private var isBusy: Bool { vm.busyTranslations.contains(mod.folderName) }
    private var update: NexusModSearch.Hit? { vm.translationUpdateAvailable(for: mod) }
    private var showUndeclared: Bool { installed == nil && vm.hasUndeclaredFrenchTranslation(for: mod) }

    private var hits: [NexusModSearch.Hit]? {
        let folder = mod.folderName
        return FrenchTranslationSweep.shownHits(
            own: vm.translationHits[folder],
            entry: vm.translationSweep.entry(for: folder),
            installed: installed ?? vm.declaredTracked(for: mod)
        )
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(localization.L(L10n.Mods.translationSection))
                        .font(.headline)
                        .accessibilityAddTraits(.isHeader)
                    Text(mod.name)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                Spacer()
            }
            .padding(.horizontal, AppDesign.Spacing.xl)
            .padding(.vertical, AppDesign.Spacing.md)
            .background(.bar)
            Divider()

            Form {
                if let installed {
                    Section {
                        HStack(spacing: AppDesign.Spacing.sm) {
                            Image(systemName: "checkmark.seal.fill")
                                .foregroundStyle(AppDesign.Color.installed)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(installed.nexusName)
                                    .font(.body.weight(.medium))
                                    .lineLimit(1)
                                    .truncationMode(.middle)
                                Text(localization.L(L10n.Mods.translationInPlace))
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            if let newer = update {
                                Button(localization.L(L10n.Mods.translationUpdate)) {
                                    vm.installTranslation(newer, into: mod)
                                }
                                .buttonStyle(.borderedProminent)
                                .controlSize(.small)
                                .disabled(isBusy || vm.nexusDirectDownloadUnavailable)
                            }
                            Button(localization.L(L10n.Mods.translationRemove), role: .destructive) {
                                vm.removeTranslation(from: mod)
                            }
                            .buttonStyle(.bordered)
                            .controlSize(.small)
                            .disabled(isBusy)
                        }
                    }
                } else if let declared {
                    Section {
                        HStack(spacing: AppDesign.Spacing.sm) {
                            Image(systemName: "person.crop.rectangle.badge.checkmark")
                                .foregroundStyle(.tint)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(declared.nexusName)
                                    .font(.body.weight(.medium))
                                    .lineLimit(1)
                                    .truncationMode(.middle)
                                Text(localization.L(L10n.Mods.translationDeclared))
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            if let newer = update {
                                Button(localization.L(L10n.Mods.translationUpdate)) {
                                    vm.installTranslation(newer, into: mod)
                                }
                                .buttonStyle(.borderedProminent)
                                .controlSize(.small)
                                .disabled(isBusy || vm.nexusDirectDownloadUnavailable)
                            }
                            Button(localization.L(L10n.Mods.translationUndeclare), role: .destructive) {
                                vm.undeclareTranslation(for: mod)
                            }
                            .buttonStyle(.bordered)
                            .controlSize(.small)
                        }
                    }
                }

                if showUndeclared {
                    Section {
                        HStack(alignment: .top, spacing: AppDesign.Spacing.md) {
                            Image(systemName: "questionmark.circle")
                                .foregroundStyle(.orange)
                                .padding(.top, 2)
                            VStack(alignment: .leading, spacing: 4) {
                                Text(localization.L(L10n.Mods.translationUndeclared))
                                    .font(.body.weight(.medium))
                                Text(String(format: localization.L(L10n.Mods.translationUndeclaredHint),
                                            vm.activeTranslationLanguage.smapiCode))
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                            Spacer(minLength: AppDesign.Spacing.sm)
                            Button(localization.L(L10n.Mods.translationDeclare)) {
                                showDeclareSheet = true
                            }
                            .buttonStyle(.bordered)
                            .controlSize(.small)
                        }
                        .padding(.vertical, 2)
                    }
                }

                Section(localization.L(L10n.FrTranslations.segmentNexusShort)) {
                    if !vm.hasNexusApiKey {
                        NexusAccessNote(message: localization.L(L10n.Mods.nexusNoApiKey),
                                        navigation: vm.navigationStore, localization: localization)
                    } else if isSearching {
                        HStack(spacing: AppDesign.Spacing.sm) {
                            ProgressView().controlSize(.small)
                            Text(localization.L(L10n.Mods.translationSearching))
                                .font(.callout)
                                .foregroundStyle(.secondary)
                        }
                    } else if let hits {
                        if hits.isEmpty {
                            Text(localization.L(L10n.Mods.translationNoneFound))
                                .font(.callout)
                                .foregroundStyle(.secondary)
                        } else {
                            ForEach(hits.prefix(6)) { hit in
                                candidateRow(hit)
                            }
                        }
                    } else {
                        Text(localization.L(L10n.Mods.translationNoneFound))
                            .font(.callout)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .formStyle(.grouped)
            .scrollContentBackground(.hidden)

            Divider()
            HStack {
                Button {
                    vm.searchTranslations(for: mod)
                } label: {
                    if isSearching {
                        ProgressView().controlSize(.small)
                    } else {
                        Label(localization.L(L10n.FrTranslations.rescan), systemImage: "arrow.clockwise")
                    }
                }
                .disabled(isSearching || isBusy || !vm.hasNexusApiKey)

                Spacer()

                Button(localization.L(L10n.Main.close)) {
                    dismiss()
                }
                .keyboardShortcut(.cancelAction)
            }
            .padding(.horizontal, AppDesign.Spacing.xl)
            .padding(.vertical, AppDesign.Spacing.md)
            .background(.bar)
        }
        .frame(minWidth: 520, idealWidth: 580, minHeight: 340, idealHeight: 440)
        .sheet(isPresented: $showDeclareSheet) {
            declareSheet
        }
    }

    @ViewBuilder
    private func candidateRow(_ hit: NexusModSearch.Hit) -> some View {
        let openNexusURL = {
            if let url = URL(string: "https://www.nexusmods.com/stardewvalley/mods/\(hit.modId)?tab=files") {
                NSWorkspace.shared.open(url)
            }
        }
        HStack(spacing: AppDesign.Spacing.md) {
            VStack(alignment: .leading, spacing: 2) {
                Text(hit.name)
                    .font(.body.weight(.medium))
                    .lineLimit(1)
                    .truncationMode(.middle)
                Text(String(format: localization.L(L10n.Mods.translationFromNexus), hit.uploader,
                            hit.updatedAt.map { $0.formatted(date: .abbreviated, time: .omitted) } ?? "—"))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: AppDesign.Spacing.sm)
            if vm.nexusDirectDownloadUnavailable {
                Button(action: openNexusURL) {
                    Label(localization.L(L10n.Mods.translationOpenNexus), systemImage: "arrow.up.right.square")
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
                .help(localization.L(L10n.Mods.premiumOnlyHint))
            } else {
                let actionTitle = localization.L(installed?.nexusModId == hit.modId
                                                 ? L10n.Mods.translationUpdate : L10n.Mods.translationInstall)
                Menu {
                    Button(action: openNexusURL) {
                        Label(localization.L(L10n.Mods.translationOpenNexus), systemImage: "arrow.up.right.square")
                    }
                } label: {
                    Text(actionTitle)
                } primaryAction: {
                    vm.installTranslation(hit, into: mod)
                }
                .menuStyle(.borderedButton)
                .controlSize(.small)
                .fixedSize()
                .disabled(isBusy)
            }
        }
        .padding(.vertical, 2)
    }

    private var declareSheet: some View {
        VStack(spacing: 0) {
            HStack {
                Text(localization.L(L10n.Mods.translationDeclareTitle))
                    .font(.headline)
                Spacer()
            }
            .padding(.horizontal, AppDesign.Spacing.xl)
            .padding(.vertical, AppDesign.Spacing.md)
            .background(.bar)
            Divider()

            Form {
                Section {
                    LabeledContent(localization.L(L10n.Mods.translationDeclareNexusId)) {
                        TextField("", text: $declareModId)
                            .labelsHidden()
                    }
                    LabeledContent(localization.L(L10n.Mods.translationDeclareName)) {
                        TextField("", text: $declareName)
                            .labelsHidden()
                    }
                    LabeledContent(localization.L(L10n.Mods.translationDeclareVersion)) {
                        TextField("", text: $declareVersion)
                            .labelsHidden()
                    }
                } footer: {
                    Text(localization.L(L10n.Mods.translationDeclareExplainer))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .formStyle(.grouped)
            .scrollContentBackground(.hidden)

            Divider()
            HStack {
                Spacer()
                Button(localization.L(L10n.Saves.cancel)) {
                    showDeclareSheet = false
                }
                .keyboardShortcut(.cancelAction)

                Button(localization.L(L10n.Mods.translationDeclareConfirm)) {
                    if let modId = Int(declareModId.trimmingCharacters(in: .whitespaces)), modId > 0 {
                        let version = declareVersion.trimmingCharacters(in: .whitespaces)
                        vm.declareTranslation(
                            modId: modId,
                            name: declareName.trimmingCharacters(in: .whitespaces),
                            version: version.isEmpty ? nil : version,
                            updatedAt: nil,
                            for: mod)
                    }
                    showDeclareSheet = false
                }
                .buttonStyle(.borderedProminent)
                .keyboardShortcut(.defaultAction)
                .disabled(Int(declareModId.trimmingCharacters(in: .whitespaces)) ?? 0 <= 0
                          || declareName.trimmingCharacters(in: .whitespaces).isEmpty)
            }
            .padding(.horizontal, AppDesign.Spacing.xl)
            .padding(.vertical, AppDesign.Spacing.md)
            .background(.bar)
        }
        .frame(width: 440, height: 300)
    }
}
