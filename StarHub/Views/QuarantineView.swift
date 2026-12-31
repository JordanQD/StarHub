import SwiftUI

private struct QuarantineTreeNode: Identifiable {
    let id: String
    let name: String
    let relativePath: String
    let trashFolder: String
    let isDirectory: Bool
    let reasonText: String
    let dateText: String
    var children: [QuarantineTreeNode]?
}

/// Native Finder-style Quarantine outline table matching macOS Finder list view.
struct QuarantineView: View {
    var vm: StarHubViewModel
    @ObservedObject var localization: LocalizationStore
    var embedded: Bool = false
    @Binding var externalSearchText: String
    @Binding var externalShowEmptyConfirmation: Bool
    var openFolderTrigger: Int = 0

    @State private var localSearchText = ""
    @State private var searchPresented = false
    @State private var selection: Set<String> = []
    @State private var localShowEmptyConfirmation = false

    init(vm: StarHubViewModel,
         localization: LocalizationStore,
         embedded: Bool = false,
         searchText: Binding<String> = .constant(""),
         showEmptyConfirmation: Binding<Bool> = .constant(false),
         openFolderTrigger: Int = 0) {
        self.vm = vm
        self.localization = localization
        self.embedded = embedded
        self._externalSearchText = searchText
        self._externalShowEmptyConfirmation = showEmptyConfirmation
        self.openFolderTrigger = openFolderTrigger
    }

    private var activeSearchText: Binding<String> {
        embedded ? $externalSearchText : $localSearchText
    }

    private var activeShowEmptyConfirmation: Binding<Bool> {
        embedded ? $externalShowEmptyConfirmation : $localShowEmptyConfirmation
    }

    private var trimmedSearch: String {
        activeSearchText.wrappedValue.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var allEntries: [ModTrash.QuarantineEntry] {
        vm.maintenanceStore.quarantineEntries
    }

    private var treeRoots: [QuarantineTreeNode] {
        let grouped = Dictionary(grouping: allEntries, by: \.folder)
        let sortedFolders = grouped.keys.sorted(by: >)
        let roots = sortedFolders.compactMap { folder -> QuarantineTreeNode? in
            guard let entries = grouped[folder], !entries.isEmpty else { return nil }
            let dateStr = entries.first?.date.map {
                DateFormatter.localizedString(from: $0, dateStyle: .short, timeStyle: .short)
            } ?? ""
            let displayName = dateStr.isEmpty ? folder : dateStr
            let children = buildFolderChildren(trashFolder: folder, entries: entries, dateText: dateStr)
            let leafCount = countLeaves(in: children)
            let summary = String(format: localization.L(L10n.Quarantine.itemsQuarantined), Int64(leafCount))
            return QuarantineTreeNode(
                id: folder,
                name: displayName,
                relativePath: "",
                trashFolder: folder,
                isDirectory: true,
                reasonText: summary,
                dateText: dateStr,
                children: children.isEmpty ? nil : children
            )
        }
        guard !trimmedSearch.isEmpty else { return roots }
        return roots.compactMap { filterTree($0, query: trimmedSearch) }
    }

    private func buildFolderChildren(trashFolder: String,
                                     entries: [ModTrash.QuarantineEntry],
                                     dateText: String) -> [QuarantineTreeNode] {
        // Mutable trie builder to faithfully reconstruct arbitrary nested directory hierarchies.
        final class BuilderNode {
            let name: String
            let relativePath: String
            var isDirectory: Bool
            var reasonText: String
            var children: [String: BuilderNode] = [:]

            init(name: String, relativePath: String, isDirectory: Bool, reasonText: String) {
                self.name = name
                self.relativePath = relativePath
                self.isDirectory = isDirectory
                self.reasonText = reasonText
            }
        }

        let root = BuilderNode(name: "", relativePath: "", isDirectory: true, reasonText: "")

        for entry in entries {
            let reason = localizedReason(for: entry)
            let leafPaths: [String] = entry.removedItems.isEmpty
                ? [entry.name]
                : entry.removedItems.map { "\(entry.name)/\($0)" }

            for path in leafPaths {
                let parts = path.split(separator: "/").map(String.init)
                guard !parts.isEmpty else { continue }
                var current = root
                var prefix = ""
                for (idx, part) in parts.enumerated() {
                    prefix = prefix.isEmpty ? part : "\(prefix)/\(part)"
                    let isLast = idx == parts.count - 1
                    if let existing = current.children[part] {
                        if !isLast { existing.isDirectory = true }
                        current = existing
                    } else {
                        let node = BuilderNode(
                            name: part,
                            relativePath: prefix,
                            isDirectory: !isLast,
                            reasonText: isLast ? reason : ""
                        )
                        current.children[part] = node
                        current = node
                    }
                }
            }
        }

        func freeze(_ builder: BuilderNode) -> [QuarantineTreeNode] {
            builder.children.values
                .sorted { lhs, rhs in
                    if lhs.isDirectory != rhs.isDirectory { return lhs.isDirectory }
                    return lhs.name.localizedStandardCompare(rhs.name) == .orderedAscending
                }
                .map { child in
                    let sub = freeze(child)
                    return QuarantineTreeNode(
                        id: "\(trashFolder)/\(child.relativePath)",
                        name: child.name,
                        relativePath: child.relativePath,
                        trashFolder: trashFolder,
                        isDirectory: child.isDirectory,
                        reasonText: child.isDirectory ? "" : child.reasonText,
                        dateText: child.isDirectory ? "" : dateText,
                        children: sub.isEmpty ? nil : sub
                    )
                }
        }

        return freeze(root)
    }

    private func countLeaves(in nodes: [QuarantineTreeNode]) -> Int {
        nodes.reduce(0) { sum, node in
            if let children = node.children, !children.isEmpty {
                return sum + countLeaves(in: children)
            }
            return sum + 1
        }
    }

    private func filterTree(_ node: QuarantineTreeNode, query: String) -> QuarantineTreeNode? {
        let selfMatches = node.name.localizedCaseInsensitiveContains(query)
            || node.reasonText.localizedCaseInsensitiveContains(query)
        if selfMatches { return node }
        guard let children = node.children else { return nil }
        let matchedChildren = children.compactMap { filterTree($0, query: query) }
        guard !matchedChildren.isEmpty else { return nil }
        var copy = node
        copy.children = matchedChildren
        return copy
    }

    private func flattenNodes(_ nodes: [QuarantineTreeNode]) -> [String: QuarantineTreeNode] {
        var map: [String: QuarantineTreeNode] = [:]
        func walk(_ list: [QuarantineTreeNode]) {
            for item in list {
                map[item.id] = item
                if let children = item.children { walk(children) }
            }
        }
        walk(nodes)
        return map
    }

    var body: some View {
        let quarantineDir = quarantinePath
        let report = vm.maintenanceStore.lastRepairReport
        let duplicates = report?.duplicates ?? []
        let reviewItems = report?.reviewItems ?? []
        let roots = treeRoots
        let totalLeaves = countLeaves(in: roots)
        let isCompletelyEmpty = allEntries.isEmpty && duplicates.isEmpty && reviewItems.isEmpty

        let core = VStack(spacing: 0) {
            if let result = vm.maintenanceStore.quarantineMessage {
                statusMessageBanner(result)
                Divider()
            }

            if !duplicates.isEmpty || !reviewItems.isEmpty {
                advisoryStrip(duplicates: duplicates, reviewItems: reviewItems)
                Divider()
            }

            if isCompletelyEmpty {
                ContentUnavailableView(
                    localization.L(L10n.Quarantine.noQuarantine),
                    systemImage: "tray"
                )
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if roots.isEmpty && !trimmedSearch.isEmpty {
                ContentUnavailableView {
                    Label(localization.L(L10n.Discovery.noMatch), systemImage: "magnifyingglass")
                } actions: {
                    Button(localization.L(L10n.Discovery.clearSearch)) {
                        activeSearchText.wrappedValue = ""
                    }
                    .buttonStyle(.bordered)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if !roots.isEmpty {
                quarantineTable(roots)
            } else {
                Spacer(minLength: 0)
            }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if !allEntries.isEmpty {
                statusBar(shownCount: totalLeaves)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(AppDesign.Color.windowBg)
        .onChange(of: openFolderTrigger) { _, _ in
            openQuarantineFolder()
        }
        .confirmationDialog(
            localization.L(L10n.Quarantine.emptyConfirmTitle),
            isPresented: activeShowEmptyConfirmation,
            titleVisibility: .visible
        ) {
            Button(localization.L(L10n.Quarantine.emptyTrash), role: .destructive) {
                emptyToMacTrash()
            }
            Button(localization.L(L10n.Profiles.cancel), role: .cancel) {}
        } message: {
            Text(localization.L(L10n.Quarantine.emptyConfirmMessage))
        }

        if embedded {
            core
        } else {
            core
                .searchable(text: $localSearchText, isPresented: $searchPresented,
                            placement: .toolbar, prompt: localization.L(L10n.Mods.searchMods))
                .background {
                    Button(localization.L(L10n.Mods.searchMods)) { searchPresented = true }
                        .keyboardShortcut("f", modifiers: .command)
                        .opacity(0)
                        .accessibilityHidden(true)
                }
                .toolbar {
                    ToolbarItemGroup(placement: .automatic) {
                        if vm.scanStore.scanProgress != nil {
                            ProgressView().controlSize(.small)
                        }

                        Button(action: { vm.refresh() }) {
                            Label(localization.L(L10n.Quarantine.rescan), systemImage: "arrow.clockwise")
                        }
                        .help(localization.L(L10n.Quarantine.rescan))
                        .disabled(vm.scanStore.scanProgress != nil)

                        Button(action: openQuarantineFolder) {
                            Label(localization.L(L10n.Quarantine.openFolder), systemImage: "folder")
                        }
                        .help(localization.L(L10n.Quarantine.openFolder))
                        .disabled(quarantineDir == nil)

                        Button(role: .destructive, action: { localShowEmptyConfirmation = true }) {
                            Label(localization.L(L10n.Quarantine.emptyTrash), systemImage: "trash")
                        }
                        .help(localization.L(L10n.Quarantine.emptyTrash))
                        .disabled(quarantineDir == nil)
                    }

                    if #available(macOS 26.0, *) {
                        DefaultToolbarItem(kind: .search, placement: .automatic)
                    }
                }
        }
    }

    // MARK: - Native Finder-Style Outline Table

    private func quarantineTable(_ roots: [QuarantineTreeNode]) -> some View {
        let byId = flattenNodes(roots)

        return Table(of: QuarantineTreeNode.self, selection: $selection) {
            TableColumn(localization.L(L10n.Mods.tableName)) { node in
                HStack(spacing: 6) {
                    Image(systemName: node.isDirectory ? "folder.fill" : "doc")
                        .foregroundStyle(node.isDirectory ? Color.accentColor : .secondary)
                        .frame(width: 16, alignment: .center)

                    Text(node.name)
                        .font(.body)
                        .lineLimit(1)
                        .truncationMode(.middle)
                }
            }
            .width(min: 280, ideal: 400)

            TableColumn(localization.L(L10n.Quarantine.colReason)) { node in
                Text(node.reasonText)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            .width(min: 120, ideal: 160)

            TableColumn(localization.L(L10n.Quarantine.colDate)) { node in
                Text(node.dateText)
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            .width(min: 145, ideal: 165)
        } rows: {
            OutlineGroup(roots, children: \.children) { node in
                TableRow(node)
            }
        }
        .contextMenu(forSelectionType: String.self) { ids in
            if ids.count == 1, let id = ids.first, let node = byId[id] {
                Button(localization.L(L10n.ModInstall.revealInFinder)) {
                    revealNodeInFinder(node)
                }
            }
        } primaryAction: { ids in
            guard ids.count == 1, let id = ids.first, let node = byId[id] else { return }
            revealNodeInFinder(node)
        }
    }

    // MARK: - Banners & Status Bar

    private func statusMessageBanner(_ result: QuarantineMessage) -> some View {
        HStack(spacing: 8) {
            Image(systemName: result.isError ? "xmark.octagon.fill" : "checkmark.circle.fill")
                .foregroundStyle(result.isError ? AppDesign.Color.error : AppDesign.Color.success)
            Text(result.text)
                .font(.callout)
            Spacer()
        }
        .padding(.horizontal, AppDesign.Spacing.xl)
        .padding(.vertical, AppDesign.Spacing.sm)
        .background(.bar)
    }

    private func advisoryStrip(duplicates: [ModFolderRepairer.Duplicate],
                               reviewItems: [ModFolderRepairer.Item]) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            if !duplicates.isEmpty {
                DisclosureGroup {
                    VStack(alignment: .leading, spacing: 4) {
                        ForEach(duplicates.prefix(20), id: \.uniqueId) { dup in
                            HStack(spacing: 8) {
                                Text(dup.uniqueId)
                                    .font(.caption.monospaced())
                                Text("\(dup.enabledFolder) ⇄ \(dup.disabledFolder)")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                    .padding(.top, 4)
                } label: {
                    Label(
                        String(format: localization.L(L10n.Quarantine.duplicatesFound), Int64(duplicates.count)),
                        systemImage: "exclamationmark.triangle.fill"
                    )
                    .font(.callout)
                    .foregroundStyle(AppDesign.Color.warning)
                }
            }

            if !reviewItems.isEmpty {
                DisclosureGroup {
                    VStack(alignment: .leading, spacing: 4) {
                        ForEach(reviewItems, id: \.relativePath) { item in
                            HStack {
                                Text(item.relativePath)
                                    .font(.caption.monospaced())
                                    .foregroundStyle(.secondary)
                                Spacer()
                                Button(localization.L(L10n.ModInstall.revealInFinder)) {
                                    let full = URL(fileURLWithPath: vm.gameDir)
                                        .appendingPathComponent("Mods")
                                        .appendingPathComponent(item.relativePath)
                                    NSWorkspace.shared.activateFileViewerSelecting([full])
                                }
                                .buttonStyle(.bordered)
                                .controlSize(.small)
                            }
                        }
                    }
                    .padding(.top, 4)
                } label: {
                    Label(
                        localization.L(L10n.Quarantine.reviewTitle),
                        systemImage: "folder.badge.questionmark"
                    )
                    .font(.callout)
                    .foregroundStyle(.secondary)
                }
            }
        }
        .padding(.horizontal, AppDesign.Spacing.xl)
        .padding(.vertical, AppDesign.Spacing.sm)
        .background(.bar)
    }

    private func statusBar(shownCount: Int) -> some View {
        VStack(spacing: 0) {
            Divider()
            HStack {
                Spacer(minLength: 0)
                Text(String(format: localization.L(L10n.Quarantine.itemsQuarantined), Int64(shownCount)))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
                Spacer(minLength: 0)
            }
            .padding(.horizontal, AppDesign.Spacing.xl)
            .padding(.vertical, AppDesign.Spacing.xs)
        }
        .background(.bar)
    }

    // MARK: - Localization & Formatting

    private func localizedReason(for entry: ModTrash.QuarantineEntry) -> String {
        if let firstKind = entry.kinds.first {
            return firstKind.localizedLabel(localization.L)
        }
        if let inferred = Self.inferKind(from: entry) {
            return inferred.localizedLabel(localization.L)
        }
        return localization.L(L10n.Quarantine.tileQuarantined)
    }

    private static func inferKind(from entry: ModTrash.QuarantineEntry) -> ModFolderRepairer.Item.Kind? {
        let lowerReasons = entry.reasons.joined(separator: " ").lowercased()
        if lowerReasons.contains("appledouble") { return .appleDouble }
        if lowerReasons.contains("metadata") || lowerReasons.contains(".ds_store") { return .osJunkFile }
        if lowerReasons.contains("os junk folder") || lowerReasons.contains("__macosx") { return .osJunkFolder }
        if lowerReasons.contains("empty") { return .emptyFolder }
        if lowerReasons.contains("nested") { return .nestedMods }
        if lowerReasons.contains("manifest") || lowerReasons.contains("orphan") { return .orphanFolder }

        if entry.name == ".DS_Store" || entry.name == "Thumbs.db" || entry.name == "desktop.ini" {
            return .osJunkFile
        }
        if entry.name.hasPrefix("._") { return .appleDouble }
        if !entry.removedItems.isEmpty,
           entry.removedItems.allSatisfy({ $0.hasSuffix(".DS_Store") || $0.hasSuffix("Thumbs.db") }) {
            return .osJunkFile
        }
        return nil
    }

    private func removedSummary(_ items: [String]) -> String {
        guard !items.isEmpty else { return "" }
        let shown = items.prefix(3).joined(separator: ", ")
        guard items.count > 3 else { return shown }
        return shown + " " + String(format: localization.L(L10n.Quarantine.andNMore), items.count - 3)
    }

    // MARK: - Actions

    private var quarantinePath: String? {
        guard !vm.gameDir.isEmpty else { return nil }
        let gameDirURL = URL(fileURLWithPath: vm.gameDir).resolvingSymlinksInPath()
        guard let entries = try? FileManager.default.contentsOfDirectory(atPath: gameDirURL.path) else { return nil }
        if let reported = vm.maintenanceStore.lastRepairReport?.trashPath,
           FileManager.default.fileExists(atPath: reported) {
            let reportedURL = URL(fileURLWithPath: reported).resolvingSymlinksInPath()
            let lastComponent = reportedURL.lastPathComponent
            if lastComponent.hasPrefix("_Trash_"),
               reportedURL.path.hasPrefix(gameDirURL.path + "/") {
                return reported
            }
        }
        let trashFolders = entries
            .filter { $0.hasPrefix("_Trash_") }
            .sorted()
        guard let newest = trashFolders.last else { return nil }
        return (vm.gameDir as NSString).appendingPathComponent(newest)
    }

    private func openQuarantineFolder() {
        guard let path = quarantinePath else { return }
        NSWorkspace.shared.open(URL(fileURLWithPath: path))
    }

    private func revealNodeInFinder(_ node: QuarantineTreeNode) {
        guard !vm.gameDir.isEmpty else { return }
        var url = URL(fileURLWithPath: vm.gameDir)
            .appendingPathComponent(node.trashFolder)
        if !node.relativePath.isEmpty {
            url = url.appendingPathComponent(node.relativePath)
        }
        NSWorkspace.shared.activateFileViewerSelecting([url])
    }

    private func emptyToMacTrash() {
        let vm = self.vm
        guard !vm.gameDir.isEmpty else { return }
        let fm = FileManager.default
        let gameDirURL = URL(fileURLWithPath: vm.gameDir).resolvingSymlinksInPath()
        guard let entries = try? fm.contentsOfDirectory(atPath: gameDirURL.path) else { return }
        let trashURLs = entries
            .filter { $0.hasPrefix("_Trash_") }
            .map { gameDirURL.appendingPathComponent($0) }

        guard !trashURLs.isEmpty else {
            vm.maintenanceStore.setQuarantineMessage(.init(text: localization.L(L10n.Quarantine.noQuarantine), isError: false))
            return
        }

        NSWorkspace.shared.recycle(trashURLs, completionHandler: { _, error in
            DispatchQueue.main.async {
                if let error = error {
                    vm.maintenanceStore.setQuarantineMessage(.init(text: error.localizedDescription, isError: true))
                } else {
                    vm.maintenanceStore.setQuarantineMessage(.init(text: localization.L(L10n.Quarantine.emptied), isError: false))
                    vm.maintenanceStore.setRepairReport(nil)
                }
                vm.refreshTrash()
            }
        })
    }
}

extension ModFolderRepairer.Item.Kind {
    func localizedLabel(_ L: (String) -> String) -> String {
        switch self {
        case .osJunkFile:   return L(L10n.Quarantine.reasonOSJunkFile)
        case .osJunkFolder: return L(L10n.Quarantine.reasonOSJunkDir)
        case .appleDouble:  return L(L10n.Quarantine.reasonAppleDouble)
        case .emptyFolder:  return L(L10n.Quarantine.reasonEmptyFolder)
        case .orphanFolder: return L(L10n.Quarantine.reasonOrphanDir)
        case .nestedMods:   return L(L10n.Quarantine.reasonNestedMods)
        }
    }
}
