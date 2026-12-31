import SwiftUI

/// Finder-style expandable table for config backups grouped by mod.
struct ModConfigBackupsByMod: View {
    @ObservedObject var localization: LocalizationStore
    let groups: [ConfigBackupBrowser.ModGroup]
    @Binding var expanded: Set<String>
    @Binding var selection: Set<String>
    let restore: (ModConfigBackup, ModConfigBackupItem) -> Void
    let compare: (ConfigBackupBrowser.Version) -> Void
    let showRecoverable: () -> Void

    private struct Row: Identifiable {
        enum Kind {
            case group(ConfigBackupBrowser.ModGroup)
            case version(ConfigBackupBrowser.Version)
        }
        let id: String
        let kind: Kind

        static func group(_ g: ConfigBackupBrowser.ModGroup) -> Self {
            Self(id: "group:\(g.id)", kind: .group(g))
        }
        static func version(_ v: ConfigBackupBrowser.Version) -> Self {
            Self(id: "ver:\(v.id.uuidString)", kind: .version(v))
        }
    }

    var body: some View {
        let versionById = Dictionary(
            uniqueKeysWithValues: groups.flatMap(\.versions).map { ("ver:\($0.id.uuidString)", $0) }
        )

        Table(of: Row.self, selection: $selection) {
            TableColumn(localization.L(L10n.Mods.tableName)) { row in
                switch row.kind {
                case .group(let group):
                    HStack(spacing: 7) {
                        Image(systemName: "folder.fill")
                            .foregroundStyle(.tint)
                            .frame(width: 16, alignment: .center)
                        Text(group.displayName)
                            .font(AppDesign.Font.body(.medium))
                            .lineLimit(1)
                            .truncationMode(.middle)
                    }
                    .help(group.folderName)
                case .version(let version):
                    HStack(spacing: 7) {
                        Image(systemName: "doc.text")
                            .foregroundStyle(.secondary)
                            .frame(width: 16, alignment: .center)
                        Text(version.item.files.first ?? "config.json")
                            .font(AppDesign.Font.body)
                            .lineLimit(1)
                            .truncationMode(.middle)
                    }
                }
            }
            .width(min: 180, ideal: 250)

            TableColumn(localization.L(L10n.Mods.tableType)) { row in
                switch row.kind {
                case .group(let group):
                    Text(String(format: localization.L(L10n.Maintenance.archivesVersions),
                                Int64(group.versions.count), "").replacingOccurrences(of: " · ", with: ""))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                case .version(let version):
                    Text(String(format: localization.L(L10n.ModConfigBackups.filesCount),
                                Int64(version.item.files.count)))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }
            .width(min: 100, ideal: 130)

            TableColumn(localization.L(L10n.Mods.detailUpdated)) { row in
                if case .version(let version) = row.kind {
                    Text(version.backup.formattedDate)
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                        .lineLimit(1)
                }
            }
            .width(min: 120, ideal: 150)
        } rows: {
            ForEach(groups) { group in
                DisclosureTableRow(Row.group(group), isExpanded: Binding(
                    get: { expanded.contains(group.folderName) },
                    set: { isOpen in
                        if isOpen { expanded.insert(group.folderName) }
                        else { expanded.remove(group.folderName) }
                    }
                )) {
                    ForEach(group.versions) { version in
                        TableRow(Row.version(version))
                    }
                }
            }
        }
        .contextMenu(forSelectionType: String.self) { ids in
            if ids.count == 1, let id = ids.first {
                if let version = versionById[id] {
                    if version.item.configOnly != nil {
                        Button { compare(version) } label: {
                            Label(localization.L(L10n.ModConfigBackups.compare), systemImage: "doc.text.magnifyingglass")
                        }
                        Button {
                            restore(version.backup, version.item)
                        } label: {
                            Label(localization.L(L10n.ModConfigBackups.restoreVersion), systemImage: "arrow.uturn.backward")
                        }
                    } else {
                        Button(action: showRecoverable) {
                            Label(localization.L(L10n.ModConfigBackups.translationsOnly), systemImage: "globe")
                        }
                    }
                } else if id.hasPrefix("group:") {
                    let folder = String(id.dropFirst("group:".count))
                    let isOpen = expanded.contains(folder)
                    Button {
                        if isOpen { expanded.remove(folder) } else { expanded.insert(folder) }
                    } label: {
                        Label(localization.L(isOpen ? L10n.Main.collapse : L10n.Main.expand),
                              systemImage: isOpen ? "chevron.up" : "chevron.down")
                    }
                }
            }
        } primaryAction: { ids in
            guard ids.count == 1, let id = ids.first else { return }
            if id.hasPrefix("group:") {
                let folder = String(id.dropFirst("group:".count))
                if expanded.contains(folder) { expanded.remove(folder) } else { expanded.insert(folder) }
            } else if let version = versionById[id], version.item.configOnly != nil {
                compare(version)
            }
        }
        .onKeyPress(.return) {
            guard selection.count == 1, let id = selection.first else { return .ignored }
            if id.hasPrefix("group:") {
                let folder = String(id.dropFirst("group:".count))
                if expanded.contains(folder) { expanded.remove(folder) } else { expanded.insert(folder) }
                return .handled
            } else if let version = versionById[id], version.item.configOnly != nil {
                compare(version)
                return .handled
            }
            return .ignored
        }
        .onExitCommand { selection = [] }
    }

    private func subtitle(_ group: ConfigBackupBrowser.ModGroup) -> String {
        let versions = String(format: localization.L(L10n.ModConfigBackups.versions),
                              group.versions.count, group.versions.first?.backup.formattedDate ?? "—")
        guard let parent = group.parentFolderName else { return versions }
        return versions + " — " + String(format: localization.L(L10n.ModConfigBackups.partOfGroup), parent)
    }
}
