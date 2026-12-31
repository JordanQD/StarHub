import SwiftUI

/// Native `Table` row model for `ModProfilesView`, matching `ModListView`'s
/// Finder-style table architecture.
private struct ProfileTableEntry: Identifiable {
    let profile: ModProfile
    let isActive: Bool
    let modCount: Int
    let issueCount: Int
    let configCount: Int
    let hasOrphanConfigs: Bool
    let translation: ProfileTranslationSummary?

    var id: UUID { profile.id }
    var name: String { profile.name }
    var activeRank: Int { isActive ? 0 : 1 }
}

struct ModProfilesView: View {
    var vm: StarHubViewModel
    @ObservedObject var localization: LocalizationStore
    @Binding var currentTab: SidebarDestination

    @State private var searchText = ""
    @State private var searchPresented = false
    @State private var showInspector = true
    @State private var selection: Set<UUID> = []
    @State private var sortOrder: [KeyPathComparator<ProfileTableEntry>] = [
        .init(\.activeRank, order: .forward),
        .init(\.name, order: .forward)
    ]

    @State private var isShowingNewProfileAlert = false
    @State private var newProfileName = ""
    @State private var renamingProfile: ModProfile?
    @State private var renameText = ""
    @State private var profileToDelete: ModProfile?
    @State private var profileImportingFavorites: ModProfile?
    @State private var profileImportingBlacklisted: ModProfile?
    @State private var showHistorySheet = false

    private var trimmedSearch: String {
        searchText.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var tableEntries: [ProfileTableEntry] {
        let scanned = vm.scanStore.mods
        let flattened = scanned.flattenedMods
        let installedIds = scanned.allUniqueIds
        let needle = trimmedSearch

        let filtered = needle.isEmpty
            ? profiles
            : profiles.filter { $0.name.localizedCaseInsensitiveContains(needle) }

        let entries = filtered.map { profile -> ProfileTableEntry in
            let missingCount = ProfileDiagnostics.missingMods(
                in: profile,
                installedUniqueIds: installedIds,
                backupNames: [:],
                nexusHints: [:]
            ).count
            let gapCount = ProfileDiagnostics.dependencyGaps(
                in: profile,
                installedMods: flattened
            ).count
            let configs = ProfileConfigOverview.load(profileId: profile.id, installed: flattened)
            return ProfileTableEntry(
                profile: profile,
                isActive: vm.activeProfileId == profile.id,
                modCount: profile.enabledModIds.count,
                issueCount: missingCount + gapCount,
                configCount: configs.total,
                hasOrphanConfigs: !configs.orphans.isEmpty,
                translation: vm.translationSummary(for: profile)
            )
        }
        return entries.sorted(using: sortOrder)
    }

    private var selectedEntry: ProfileTableEntry? {
        guard selection.count == 1, let id = selection.first else { return nil }
        return tableEntries.first(where: { $0.id == id })
    }

    private var toolbarTargetEntry: ProfileTableEntry? {
        selectedEntry ?? tableEntries.first(where: \.isActive) ?? tableEntries.first
    }

    var body: some View {
        VStack(spacing: 0) {
            KeybindPlanProfileBanner(viewModel: vm, localization: localization)

            if profiles.isEmpty {
                ContentUnavailableView {
                    Label(localization.L(L10n.Profiles.noProfiles), systemImage: "person.2.slash")
                } actions: {
                    Button(localization.L(L10n.Profiles.addProfile)) {
                        presentNewProfileAlert()
                    }
                    .buttonStyle(.borderedProminent)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                let entries = tableEntries
                if entries.isEmpty {
                    ContentUnavailableView {
                        Label(localization.L(L10n.Discovery.noMatch), systemImage: "magnifyingglass")
                    } actions: {
                        Button(localization.L(L10n.Discovery.clearSearch)) {
                            searchText = ""
                        }
                        .buttonStyle(.bordered)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    profilesTable(entries)
                }
            }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if !profiles.isEmpty {
                statusBar
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(AppDesign.Color.windowBg)
        .navigationSubtitle(headerSummary)
        .inspector(isPresented: $showInspector) {
            inspectorContent
                .inspectorColumnWidth(min: 280, ideal: 300, max: 380)
        }
        .searchable(text: $searchText, isPresented: $searchPresented,
                    placement: .toolbar, prompt: localization.L(L10n.Profiles.searchPlaceholder))
        .background {
            Button(localization.L(L10n.Profiles.searchPlaceholder)) { searchPresented = true }
                .keyboardShortcut("f", modifiers: .command)
                .opacity(0)
                .accessibilityHidden(true)
        }
        .toolbar {
            ToolbarItem {
                Button {
                    presentNewProfileAlert()
                } label: {
                    Label(localization.L(L10n.Profiles.addProfile), systemImage: "plus")
                }
                .help(localization.L(L10n.Profiles.addProfile))
            }

            if #available(macOS 26.0, *) {
                ToolbarSpacer(.fixed)
            }

            ToolbarItemGroup(placement: .automatic) {
                if let target = toolbarTargetEntry {
                    Menu {
                        profileContextActions(for: target)
                    } label: {
                        Label(localization.L(L10n.Mods.moreActions), systemImage: "ellipsis.circle")
                    }
                    .help(localization.L(L10n.Mods.moreActions))
                }

                Button {
                    showHistorySheet = true
                } label: {
                    Label(localization.L(L10n.Mods.tabHistory), systemImage: "clock.arrow.circlepath")
                }
                .help(localization.L(L10n.Mods.tabHistory))

                Button {
                    showInspector.toggle()
                } label: {
                    Label(localization.L(L10n.Mods.tabOverview), systemImage: "sidebar.trailing")
                }
                .help(localization.L(L10n.Mods.tabOverview))
            }

            if #available(macOS 26.0, *) {
                DefaultToolbarItem(kind: .search, placement: .automatic)
            }
        }
        .sheet(isPresented: $showHistorySheet) {
            ActivationHistorySheet(viewModel: vm, localization: localization, isPresented: $showHistorySheet)
        }
        // Create
        .alert(localization.L(L10n.Profiles.createNewProfile), isPresented: $isShowingNewProfileAlert) {
            TextField(localization.L(L10n.Profiles.profileNamePlaceholder), text: $newProfileName)
            Button(localization.L(L10n.Profiles.createEmpty)) { createProfile(seed: .empty) }
                .disabled(trimmedNewProfileName.isEmpty)
            Button(localization.L(L10n.Profiles.createFromCurrent)) { createProfile(seed: .currentlyEnabledMods) }
                .disabled(trimmedNewProfileName.isEmpty)
            Button(localization.L(L10n.Profiles.cancel), role: .cancel) { newProfileName = "" }
        } message: {
            Text(localization.L(L10n.Profiles.newProfileNote))
        }
        // Rename
        .alert(localization.L(L10n.Profiles.renameTitle), isPresented: Binding(
            get: { renamingProfile != nil },
            set: { if !$0 { renamingProfile = nil } }
        )) {
            TextField(localization.L(L10n.Profiles.profileNamePlaceholder), text: $renameText)
            Button(localization.L(L10n.Profiles.save)) {
                let name = renameText.trimmingCharacters(in: .whitespacesAndNewlines)
                if let p = renamingProfile, !name.isEmpty { vm.renameProfile(id: p.id, newName: name) }
                renamingProfile = nil
            }
            Button(localization.L(L10n.Profiles.cancel), role: .cancel) { renamingProfile = nil }
        }
        // Delete confirmation
        .itemConfirmationDialog(
            profileToDelete.map { String(format: localization.L(L10n.Profiles.deleteConfirm), $0.name) } ?? "",
            item: $profileToDelete
        ) { target in
            ForEach(deletionSuccessors) { successor in
                Button(String(format: localization.L(L10n.Profiles.deleteActivateNamed), successor.name)) {
                    vm.deleteProfile(id: target.id)
                    vm.applyProfile(id: successor.id)
                    profileToDelete = nil
                }
                .disabled(vm.isApplyingProfile)
            }
            Button(deletionSuccessors.isEmpty
                   ? localization.L(L10n.Profiles.delete)
                   : localization.L(L10n.Profiles.deleteWithoutActivating),
                   role: .destructive) {
                vm.deleteProfile(id: target.id)
                profileToDelete = nil
            }
            Button(localization.L(L10n.Profiles.cancel), role: .cancel) { profileToDelete = nil }
        } message: { _ in
            Text(profileDeletionMessage)
        }
        // Import favorites confirmation (active profile)
        .confirmationDialog(
            profileImportingFavorites.map {
                String(format: localization.L(L10n.Profiles.importFavoritesConfirm), $0.name)
            } ?? "",
            isPresented: Binding(
                get: { profileImportingFavorites != nil },
                set: { if !$0 { profileImportingFavorites = nil } }
            ),
            titleVisibility: .visible
        ) {
            Button(localization.L(L10n.Profiles.importFavoritesConfirmAction)) {
                if let p = profileImportingFavorites { runFavoriteImport(into: p) }
                profileImportingFavorites = nil
            }
            Button(localization.L(L10n.Profiles.cancel), role: .cancel) { profileImportingFavorites = nil }
        }
        // Import blacklisted confirmation (active profile)
        .confirmationDialog(
            profileImportingBlacklisted.map {
                String(format: localization.L(L10n.Profiles.importBlacklistedConfirm), $0.name)
            } ?? "",
            isPresented: Binding(
                get: { profileImportingBlacklisted != nil },
                set: { if !$0 { profileImportingBlacklisted = nil } }
            ),
            titleVisibility: .visible
        ) {
            Button(localization.L(L10n.Profiles.importBlacklistedConfirmAction)) {
                if let p = profileImportingBlacklisted { runBlacklistedImport(into: p) }
                profileImportingBlacklisted = nil
            }
            Button(localization.L(L10n.Profiles.cancel), role: .cancel) { profileImportingBlacklisted = nil }
        }
        .task { vm.refreshProfileTranslationCoverage() }
        .onAppear(perform: consumePreviewRequest)
        .onChange(of: navigation.pendingProfilePreview) { _, _ in consumePreviewRequest() }
    }

    // MARK: - Native Right Inspector

    @ViewBuilder
    private var inspectorContent: some View {
        if let target = selectedEntry {
            ProfileInspectorView(
                viewModel: vm,
                localization: localization,
                profile: target.profile,
                isActive: target.isActive,
                onActivate: { vm.applyProfile(id: target.id) },
                onManageMods: {
                    vm.applyProfile(id: target.id)
                    currentTab = .mods
                },
                onOpenTranslation: { folderName in
                    vm.navigationStore.openModTranslation(folderName: folderName, returnTo: .profiles)
                }
            )
        } else {
            ContentUnavailableView {
                Label(localization.L(L10n.Profiles.title), systemImage: "person.2")
            } description: {
                Text(localization.L(L10n.Profiles.inspectorEmpty))
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    // MARK: - Native Finder-Style Table (matching ModListView+Table)

    private func profilesTable(_ entries: [ProfileTableEntry]) -> some View {
        let byId = Dictionary(uniqueKeysWithValues: entries.map { ($0.id, $0) })

        return Table(entries, selection: $selection, sortOrder: $sortOrder) {
            TableColumn(localization.L(L10n.Mods.tableName), value: \.name) { row in
                HStack(spacing: 7) {
                    Group {
                        if vm.applyingProfileId == row.id {
                            ProgressView().controlSize(.mini)
                        } else if row.isActive {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundStyle(AppDesign.Color.installed)
                                .help(localization.L(L10n.Profiles.active))
                        } else {
                            Image(systemName: "circle")
                                .foregroundStyle(.tertiary)
                        }
                    }
                    .frame(width: 16, alignment: .center)

                    Text(row.profile.name)
                        .font(.body.weight(row.isActive ? .semibold : .regular))
                        .lineLimit(1)
                    if let anomaly = vm.profileAnomaly(for: row.profile) {
                        Button {
                            vm.remedy(anomaly, for: row.profile)
                        } label: {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .foregroundStyle(AppDesign.Color.warning)
                        }
                        .buttonStyle(.borderless)
                        .disabled(vm.isApplyingProfile)
                    }
                }
            }
            .width(min: 200, ideal: 300)

            TableColumn(localization.L(L10n.Profiles.colMods), value: \.modCount) { row in
                Text("\(row.modCount)")
                    .monospacedDigit()
                    .foregroundStyle(.primary)
            }
            .width(min: 60, ideal: 80)

            TableColumn(localization.L(L10n.Profiles.colIssues), value: \.issueCount) { row in
                HStack(spacing: 4) {
                    if row.issueCount > 0 {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .font(.caption2)
                            .foregroundStyle(AppDesign.Color.warning)
                    }
                    Text("\(row.issueCount)")
                        .monospacedDigit()
                        .foregroundStyle(row.issueCount > 0 ? AppDesign.Color.warning : .secondary)
                }
            }
            .width(min: 60, ideal: 80)

            TableColumn(localization.L(L10n.Profiles.colConfigs), value: \.configCount) { row in
                Text(row.configCount > 0 ? "\(row.configCount)" : "—")
                    .monospacedDigit()
                    .foregroundStyle(row.hasOrphanConfigs ? AppDesign.Color.warning : .secondary)
            }
            .width(min: 60, ideal: 80)

            TableColumn(localization.L(L10n.Mods.diffTab)) { row in
                if let summary = row.translation, !summary.isEmpty {
                    Text("\(summary.displayPercent)%")
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                } else if vm.isMeasuringProfileTranslation {
                    ProgressView().controlSize(.mini)
                } else {
                    Text("—").foregroundStyle(.secondary)
                }
            }
            .width(min: 64, ideal: 80)
        }
        .contextMenu(forSelectionType: UUID.self) { ids in
            if ids.count == 1, let id = ids.first, let row = byId[id] {
                if !row.isActive {
                    Button { vm.applyProfile(id: row.id) } label: {
                        Label(localization.L(L10n.Profiles.activate), systemImage: "checkmark.circle")
                    }
                    .disabled(vm.isApplyingProfile)
                }
                Button {
                    vm.applyProfile(id: row.id)
                    currentTab = .mods
                } label: {
                    Label(localization.L(L10n.Profiles.manageMods), systemImage: "puzzlepiece.extension")
                }
                .disabled(vm.isApplyingProfile)
                Divider()
                profileContextActions(for: row)
            }
        } primaryAction: { ids in
            guard ids.count == 1, let id = ids.first else { return }
            selection = [id]
            showInspector = true
        }
        .onKeyPress(.return) {
            guard selectedEntry != nil else { return .ignored }
            showInspector = true
            return .handled
        }
        .onExitCommand { selection = [] }
    }

    @ViewBuilder
    private func profileContextActions(for row: ProfileTableEntry) -> some View {
        Button {
            renamingProfile = row.profile
            renameText = row.profile.name
        } label: {
            Label(localization.L(L10n.Profiles.rename), systemImage: "pencil")
        }
        Button {
            vm.duplicateProfile(id: row.id)
        } label: {
            Label(localization.L(L10n.Profiles.duplicate), systemImage: "doc.on.doc")
        }
        Divider()
        Button {
            importFavorites(into: row.profile)
        } label: {
            Label(localization.L(L10n.Profiles.importFavorites), systemImage: "star")
        }
        .disabled(vm.isApplyingProfile)
        Button {
            importBlacklisted(into: row.profile)
        } label: {
            Label(localization.L(L10n.Profiles.importBlacklisted), systemImage: "nosign")
        }
        .disabled(vm.isApplyingProfile)
        if !vm.isDefaultProfile(row.id) {
            Divider()
            Button(role: .destructive) {
                profileToDelete = row.profile
            } label: {
                Label(localization.L(L10n.Profiles.delete), systemImage: "trash")
            }
        }
    }

    private var statusBar: some View {
        VStack(spacing: 0) {
            Divider()
            HStack {
                Spacer(minLength: 0)
                Text(headerSummary)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
                    .lineLimit(1)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, AppDesign.Spacing.xl)
            .padding(.vertical, 5)
        }
        .background(.bar)
    }

    // MARK: - Helpers & Actions

    private func importFavorites(into profile: ModProfile) {
        guard !vm.favoriteMods.isEmpty else {
            vm.showToast(message: localization.L(L10n.Profiles.importFavoritesNone))
            return
        }
        if vm.activeProfileId == profile.id {
            profileImportingFavorites = profile
        } else {
            runFavoriteImport(into: profile)
        }
    }

    private func importBlacklisted(into profile: ModProfile) {
        guard !vm.blacklistedMods.isEmpty else {
            vm.showToast(message: localization.L(L10n.Profiles.importBlacklistedNone))
            return
        }
        if vm.activeProfileId == profile.id {
            profileImportingBlacklisted = profile
        } else {
            runBlacklistedImport(into: profile)
        }
    }

    private func runFavoriteImport(into profile: ModProfile) {
        let result = vm.importFavorites(into: profile.id)
        var lines: [String] = []
        if result.ids.isEmpty {
            lines.append(String(format: localization.L(L10n.Profiles.importFavoritesNothingNew), profile.name))
        } else {
            lines.append(String(format: localization.L(L10n.Profiles.importFavoritesDone),
                                result.ids.count, profile.name))
        }
        if !result.unresolved.isEmpty {
            lines.append(String(format: localization.L(L10n.Profiles.importFavoritesUnresolved),
                                result.unresolved.count,
                                result.unresolved.joined(separator: ", ")))
        }
        if result.unresolved.isEmpty {
            vm.showToast(message: lines.joined(separator: " · "))
        } else {
            vm.showModal(message: lines.joined(separator: "\n\n"))
        }
    }

    private func runBlacklistedImport(into profile: ModProfile) {
        let result = vm.importBlacklisted(into: profile.id)
        var lines: [String] = []
        if result.ids.isEmpty {
            lines.append(String(format: localization.L(L10n.Profiles.importBlacklistedNothingNew), profile.name))
        } else {
            lines.append(String(format: localization.L(L10n.Profiles.importBlacklistedDone),
                                result.ids.count, profile.name))
        }
        if !result.unresolved.isEmpty {
            lines.append(String(format: localization.L(L10n.Profiles.importBlacklistedUnresolved),
                                result.unresolved.count,
                                result.unresolved.joined(separator: ", ")))
        }
        if result.unresolved.isEmpty {
            vm.showToast(message: lines.joined(separator: " · "))
        } else {
            vm.showModal(message: lines.joined(separator: "\n\n"))
        }
    }

    private var profileDeletionMessage: String {
        var lines = [localization.L(L10n.Profiles.deleteNote),
                     localization.L(L10n.Profiles.deleteKeepsMods)]
        if deletionConfigCount > 0 {
            lines.append("\n" + String(format: localization.L(L10n.Profiles.deleteDropsConfigs),
                                       Int64(deletionConfigCount)))
        }
        return lines.joined(separator: "\n")
    }

    private var deletionConfigCount: Int {
        guard let target = profileToDelete else { return 0 }
        return ProfileConfigOverview.load(profileId: target.id, installed: vm.mods.flattenedMods).total
    }

    private var deletionSuccessors: [ModProfile] {
        guard let target = profileToDelete, vm.activeProfileId == target.id else { return [] }
        return profiles.filter { $0.id != target.id }
    }

    private var trimmedNewProfileName: String {
        newProfileName.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func presentNewProfileAlert() {
        newProfileName = localization.L(L10n.Profiles.defaultNewName)
        isShowingNewProfileAlert = true
    }

    private func createProfile(seed: ProfileSeed) {
        let name = trimmedNewProfileName
        guard !name.isEmpty else { return }
        vm.createProfile(name: name, seed: seed)
        newProfileName = ""
    }

    private func consumePreviewRequest() {
        guard let id = navigation.pendingProfilePreview else { return }
        navigation.pendingProfilePreview = nil
        selection = [id]
        showInspector = true
    }
}
