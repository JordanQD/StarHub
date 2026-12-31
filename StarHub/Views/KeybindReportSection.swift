import SwiftUI

/// Keybind diagnostics segment inside `SystemAlertsView`.
/// Uses collapsible `UpdateSectionDisclosure` groups, native `ContentUnavailableView`
/// states, toolbar-driven actions (Plan / Export / Rescan), and live search filtering.
struct KeybindReportSection: View {
    var vm: StarHubViewModel
    @ObservedObject var localization: LocalizationStore
    @ObservedObject var service: KeybindScanService
    @Binding var currentTab: SidebarDestination
    @Binding var showsPlan: Bool
    var searchText: String = ""
    var onClearSearch: () -> Void = {}

    init(vm: StarHubViewModel,
         localization: LocalizationStore,
         currentTab: Binding<SidebarDestination>,
         showsPlan: Binding<Bool>,
         searchText: String = "",
         onClearSearch: @escaping () -> Void = {}) {
        self.localization = localization
        self.vm = vm
        self.service = vm.keybindScanService
        self._currentTab = currentTab
        self._showsPlan = showsPlan
        self.searchText = searchText
        self.onClearSearch = onClearSearch
    }

    private static let autoExpandThreshold = 10

    @State private var expanded: [String: Bool] = [:]
    var noGameDir: Bool { vm.gameDir.isEmpty }

    private var trimmedQuery: String {
        searchText.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var isSearching: Bool { !trimmedQuery.isEmpty }

    private func expansion(_ key: String, defaultOpen: Bool) -> Binding<Bool> {
        if isSearching { return .constant(true) }
        return Binding(get: { expanded[key] ?? defaultOpen }, set: { expanded[key] = $0 })
    }

    var body: some View {
        Group {
            if noGameDir {
                ContentUnavailableView {
                    Label(localization.L(L10n.Keybinds.title), systemImage: "folder.badge.questionmark")
                } description: {
                    Text(localization.L(L10n.Keybinds.noGameDir))
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if service.isScanning {
                VStack(spacing: AppDesign.Spacing.md) {
                    ProgressView()
                    Text(localization.L(L10n.Keybinds.scanning))
                        .font(AppDesign.Font.body)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if let report = service.report {
                reportContent(report)
            } else {
                Color.clear
            }
        }
        .onAppear {
            consumePlanFocus()
            service.scanIfNeeded(mods: vm.scanStore.mods, gameDir: vm.gameDir)
        }
        .onChange(of: planFocusPending) { _, _ in consumePlanFocus() }
    }

    // MARK: - Report Content

    @ViewBuilder
    private func reportContent(_ report: KeybindScanner.KeybindReport) -> some View {
        if report.scannedMods == 0 {
            ContentUnavailableView {
                Label(localization.L(L10n.Keybinds.title), systemImage: "keyboard")
            } description: {
                Text(localization.L(L10n.Keybinds.noModsScanned))
            } actions: {
                Button(localization.L(L10n.Keybinds.rescan)) {
                    service.scan(mods: vm.scanStore.mods, gameDir: vm.gameDir)
                }
                .buttonStyle(.borderedProminent)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            let collisions = filteredCollisions(report.collisions)
            let gamepadCollisions = filteredCollisions(report.gamepadCollisions)
            let gameConflicts = filteredGameConflicts(report.gameConflicts)
            let unrecognized = filteredUnrecognized(report.unrecognized)
            let subsetOverlaps = filteredSubsetOverlaps(report.subsetOverlaps)
            let latentCollisions = filteredCollisions(report.latentCollisions)
            let overviewMatches = KeybindScanner.overview(report.settings, filter: .all, query: trimmedQuery)

            let hasAnyMatch = !collisions.isEmpty || !gamepadCollisions.isEmpty
                || !gameConflicts.isEmpty || !unrecognized.isEmpty
                || !subsetOverlaps.isEmpty || !latentCollisions.isEmpty
                || !overviewMatches.isEmpty

            if isSearching && !hasAnyMatch {
                ContentUnavailableView {
                    Label(localization.L(L10n.Keybinds.noMatch), systemImage: "magnifyingglass")
                } actions: {
                    Button(localization.L(L10n.Discovery.clearSearch), action: onClearSearch)
                        .buttonStyle(.bordered)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                Form {
                    if !isSearching && report.problemCount == 0
                        && report.unrecognized.isEmpty && report.subsetOverlaps.isEmpty {
                        Section {
                            HStack(spacing: AppDesign.Spacing.md) {
                                Image(systemName: "checkmark.circle.fill")
                                    .font(.system(size: 22))
                                    .foregroundStyle(AppDesign.Color.success)
                                Text(localization.L(L10n.Keybinds.empty))
                                    .font(.body.weight(.medium))
                                Spacer()
                            }
                            .padding(.vertical, 2)
                        }
                    }

                    if !collisions.isEmpty {
                        collisionsGroup(collisions, key: "collisions",
                                        header: L10n.Keybinds.collisionsHeader,
                                        icon: KeybindConflictStyle.glyph,
                                        tint: KeybindConflictStyle.color(.mods))
                            .id("collisions")
                    }
                    if !gamepadCollisions.isEmpty {
                        collisionsGroup(gamepadCollisions, key: "gamepad",
                                        header: report.gamepadOff ? L10n.Keybinds.gamepadOffHeader
                                            : L10n.Keybinds.gamepadHeader,
                                        icon: "gamecontroller",
                                        tint: KeybindConflictStyle.color(.mods))
                            .id("gamepad")
                    }
                    if !gameConflicts.isEmpty {
                        gameConflictsGroup(gameConflicts, caveatKey: report.gameControlsSource.caveatKey)
                            .id("game")
                    }
                    if !unrecognized.isEmpty {
                        unrecognizedGroup(unrecognized)
                            .id("unrecognized")
                    }
                    if !subsetOverlaps.isEmpty {
                        subsetOverlapsGroup(subsetOverlaps)
                    }
                    if !latentCollisions.isEmpty {
                        latentCollisionsGroup(latentCollisions)
                    }

                    if !report.settings.isEmpty {
                        if !isSearching {
                            KeybindKeyboardGroup(localization: localization,
                                                 settings: report.settings,
                                                 isExpanded: expansion("keyboard", defaultOpen: true),
                                                 openConfig: { openConfig($0, $1) })
                        }
                        KeybindOverviewGroup(localization: localization,
                                             bindings: report.settings,
                                             isExpanded: expansion("overview", defaultOpen: false),
                                             externalQuery: trimmedQuery,
                                             openConfig: { openConfig($0, $1) })
                    }

                    if !isSearching {
                        KeybindExclusionNotes(report: report, localization: localization)
                    }
                }
                .formStyle(.grouped)
                .scrollContentBackground(.hidden)
                .background(AppDesign.Color.windowBg)
            }
        }
    }

    // MARK: - Search Filtering

    private func matches(_ text: String) -> Bool {
        text.localizedCaseInsensitiveContains(trimmedQuery)
    }

    private func filteredCollisions(_ items: [KeybindScanner.KeybindCollision]) -> [KeybindScanner.KeybindCollision] {
        guard isSearching else { return items }
        return items.filter { c in
            matches(c.combo.display) || c.uses.contains { u in
                matches(u.modName) || matches(u.keyPath.joined(separator: "."))
            }
        }
    }

    private func filteredGameConflicts(_ items: [KeybindScanner.GameControlConflict]) -> [KeybindScanner.GameControlConflict] {
        guard isSearching else { return items }
        return items.filter { c in
            matches(c.control.name)
                || c.control.buttons.contains(where: matches)
                || c.uses.contains { u in matches(u.modName) || matches(u.keyPath.joined(separator: ".")) }
        }
    }

    private func filteredUnrecognized(_ items: [KeybindScanner.UnrecognizedKeybind]) -> [KeybindScanner.UnrecognizedKeybind] {
        guard isSearching else { return items }
        return items.filter { u in
            matches(u.modName) || matches(u.raw) || matches(u.keyPath.joined(separator: "."))
        }
    }

    private func filteredSubsetOverlaps(_ items: [KeybindScanner.SubsetOverlap]) -> [KeybindScanner.SubsetOverlap] {
        guard isSearching else { return items }
        return items.filter { o in
            matches(o.subset.display) || matches(o.superset.display) || o.uses.contains { u in
                matches(u.modName) || matches(u.keyPath.joined(separator: "."))
            }
        }
    }

    // MARK: - Rows & Actions

    private func groupedUseLine(_ use: KeybindScanner.GroupedUse) -> some View {
        let keyPathsText = use.keyPaths.map { $0.joined(separator: ".") }.joined(separator: ", ")
        return HStack(spacing: AppDesign.Spacing.sm) {
            VStack(alignment: .leading, spacing: 1) {
                HStack(spacing: AppDesign.Spacing.xs) {
                    Text(use.modName)
                        .font(AppDesign.Font.caption(.medium))
                        .lineLimit(1).truncationMode(.tail)
                    if !use.isActive {
                        Text(localization.L(L10n.Keybinds.pausedSuffix))
                            .font(AppDesign.Font.iconXS(.medium))
                            .foregroundStyle(.secondary)
                            .padding(.horizontal, AppDesign.Spacing.xs)
                            .padding(.vertical, 1)
                            .background(Color.primary.opacity(0.07), in: RoundedRectangle(cornerRadius: 4))
                    }
                }
                Text(keyPathsText)
                    .font(AppDesign.Font.monoFootnote)
                    .foregroundStyle(.secondary)
                    .lineLimit(1).truncationMode(.middle)
            }
            Spacer(minLength: AppDesign.Spacing.sm)
            configButton(modID: use.modID, keyPath: use.keyPaths.first)
        }
        .padding(.vertical, 2)
        .contextMenu {
            Button(localization.L(L10n.Settings.configModSettings)) {
                openConfig(use.modID, use.keyPaths.first)
            }
            Button(localization.L(L10n.Health.actionOpenMod)) {
                vm.navigationStore.openModDetail(folderName: use.modID, door: .alert(dependency: false))
            }
        }
    }

    private func configButton(modID: String, keyPath: [String]? = nil) -> some View {
        KeybindConfigButton(localization: localization) { openConfig(modID, keyPath) }
    }

    private func openConfig(_ modID: String, _ keyPath: [String]?) {
        if vm.openModConfig(forFolder: modID, keyPath: keyPath) {
            currentTab = .mods
        }
    }

    // MARK: - Collapsible Form Sections

    private func collapsibleSectionHeader(title: String,
                                          icon: String,
                                          tint: Color,
                                          isExpanded: Binding<Bool>) -> some View {
        Button {
            withMotion(.snappy) { isExpanded.wrappedValue.toggle() }
        } label: {
            HStack(spacing: AppDesign.Spacing.xs) {
                Image(systemName: isExpanded.wrappedValue ? "chevron.down" : "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .frame(width: 12)
                Image(systemName: icon)
                    .foregroundStyle(tint)
                Text(title)
                    .foregroundStyle(.primary)
                Spacer()
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func collisionsGroup(_ collisions: [KeybindScanner.KeybindCollision],
                                 key: String,
                                 header: String,
                                 icon: String,
                                 tint: Color) -> some View {
        let title = String(format: localization.L(header), collisions.count)
        let isExpanded = expansion(key, defaultOpen: collisions.count <= Self.autoExpandThreshold)
        return Section {
            if isExpanded.wrappedValue {
                ForEach(collisions, id: \.combo) { collision in
                    VStack(alignment: .leading, spacing: AppDesign.Spacing.xs) {
                        KeybindKeyChip(text: collision.combo.display)
                        ForEach(KeybindScanner.groupedUses(collision.uses)) { use in
                            groupedUseLine(use)
                        }
                    }
                    .padding(.vertical, 2)
                }
            }
        } header: {
            collapsibleSectionHeader(title: title, icon: icon, tint: tint, isExpanded: isExpanded)
        }
    }

    private func subsetOverlapsGroup(_ overlaps: [KeybindScanner.SubsetOverlap]) -> some View {
        let title = String(format: localization.L(L10n.Keybinds.subsetsHeader), overlaps.count)
        let isExpanded = expansion("subsets", defaultOpen: overlaps.count <= Self.autoExpandThreshold)
        return Section {
            if isExpanded.wrappedValue {
                ForEach(overlaps, id: \.self) { overlap in
                    VStack(alignment: .leading, spacing: AppDesign.Spacing.xs) {
                        HStack(spacing: AppDesign.Spacing.xs) {
                            KeybindKeyChip(text: overlap.subset.display)
                            Text("⊂").foregroundStyle(.secondary)
                            KeybindKeyChip(text: overlap.superset.display)
                        }
                        ForEach(KeybindScanner.groupedUses(overlap.uses)) { use in
                            groupedUseLine(use)
                        }
                    }
                    .padding(.vertical, 2)
                }
            }
        } header: {
            collapsibleSectionHeader(title: title,
                                     icon: AppDesign.Status.info.symbol,
                                     tint: AppDesign.Color.info,
                                     isExpanded: isExpanded)
        } footer: {
            if isExpanded.wrappedValue {
                Text(localization.L(L10n.Keybinds.subsetsHint))
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private func latentCollisionsGroup(_ collisions: [KeybindScanner.KeybindCollision]) -> some View {
        let title = String(format: localization.L(L10n.Keybinds.latentHeader), collisions.count)
        let isExpanded = expansion("latent", defaultOpen: false)
        return Section {
            if isExpanded.wrappedValue {
                ForEach(collisions, id: \.combo) { collision in
                    VStack(alignment: .leading, spacing: AppDesign.Spacing.xs) {
                        KeybindKeyChip(text: collision.combo.display)
                        ForEach(KeybindScanner.groupedUses(collision.uses)) { use in
                            groupedUseLine(use)
                        }
                    }
                    .padding(.vertical, 2)
                }
            }
        } header: {
            collapsibleSectionHeader(title: title,
                                     icon: "pause.circle",
                                     tint: .secondary,
                                     isExpanded: isExpanded)
        }
    }

    private func gameConflictsGroup(_ conflicts: [KeybindScanner.GameControlConflict],
                                    caveatKey: String) -> some View {
        let title = String(format: localization.L(L10n.Keybinds.gameHeader), conflicts.count)
        let isExpanded = expansion("game", defaultOpen: conflicts.count <= Self.autoExpandThreshold)
        return Section {
            if isExpanded.wrappedValue {
                ForEach(conflicts, id: \.control.name) { conflict in
                    VStack(alignment: .leading, spacing: AppDesign.Spacing.xs) {
                        HStack(spacing: AppDesign.Spacing.xs) {
                            ForEach(Array(conflict.control.buttons.enumerated()), id: \.offset) { index, button in
                                if index > 0 {
                                    Text("/")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                KeybindKeyChip(text: button)
                            }
                            Text(conflict.control.name)
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                        }
                        ForEach(KeybindScanner.groupedUses(conflict.uses)) { use in
                            groupedUseLine(use)
                        }
                    }
                    .padding(.vertical, 2)
                }
            }
        } header: {
            collapsibleSectionHeader(title: title,
                                     icon: KeybindConflictStyle.glyph,
                                     tint: KeybindConflictStyle.color(.game),
                                     isExpanded: isExpanded)
        } footer: {
            if isExpanded.wrappedValue {
                Text(localization.L(caveatKey))
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private func unrecognizedGroup(_ items: [KeybindScanner.UnrecognizedKeybind]) -> some View {
        let title = String(format: localization.L(L10n.Keybinds.unrecognizedHeader), items.count)
        let isExpanded = expansion("unrecognized", defaultOpen: items.count <= Self.autoExpandThreshold)
        return Section {
            if isExpanded.wrappedValue {
                ForEach(items, id: \.self) { u in
                    HStack(spacing: AppDesign.Spacing.sm) {
                        VStack(alignment: .leading, spacing: 1) {
                            Text(u.modName)
                                .font(.body.weight(.medium))
                                .lineLimit(1).truncationMode(.tail)
                            Text("\(u.keyPath.joined(separator: ".")) = \(u.raw)")
                                .font(.caption.monospaced())
                                .foregroundStyle(.secondary)
                                .lineLimit(1).truncationMode(.middle)
                        }
                        Spacer(minLength: AppDesign.Spacing.sm)
                        configButton(modID: u.modID, keyPath: u.keyPath)
                    }
                    .padding(.vertical, 2)
                    .contextMenu {
                        Button(localization.L(L10n.Settings.configModSettings)) {
                            openConfig(u.modID, u.keyPath)
                        }
                        Button(localization.L(L10n.Health.actionOpenMod)) {
                            vm.navigationStore.openModDetail(folderName: u.modID, door: .alert(dependency: false))
                        }
                    }
                }
            }
        } header: {
            collapsibleSectionHeader(title: title,
                                     icon: "questionmark.circle",
                                     tint: AppDesign.Color.warning,
                                     isExpanded: isExpanded)
        }
    }
}
