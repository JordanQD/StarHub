import SwiftUI

/// Native grouped `Form` section for kept Nexus archives, grouped by mod,
/// following macOS HIG (clean section header, `LabeledContent` rows, standard buttons).
struct MaintenanceArchivesSection: View {
    var vm: StarHubTHViewModel
    @ObservedObject var localization: LocalizationStore
    let keepNexusArchives: Bool
    let onPurgeAll: () -> Void
    let onDelete: (NexusArchiveEntry) -> Void

    var body: some View {
        if keepNexusArchives || !vm.nexusArchives.isEmpty {
            Section {
                if vm.nexusArchives.isEmpty {
                    Text(localization.L(keepNexusArchives
                              ? L10n.Maintenance.archivesEmptyOn
                              : L10n.Maintenance.archivesEmptyOff))
                        .font(AppDesign.Font.footnote)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                } else {
                    ForEach(NexusArchiveGroups.group(vm.nexusArchives)) { group in
                        groupRow(group)
                    }

                    LabeledContent {
                        Button(localization.L(L10n.Maintenance.archivesPurge), role: .destructive, action: onPurgeAll)
                            .buttonStyle(.bordered)
                    } label: {
                        Text(String(format: localization.L(L10n.Maintenance.archivesCount),
                                    vm.nexusArchives.count,
                                    SharedFormatters.bytes(vm.nexusArchives.reduce(0) { $0 + $1.byteSize })))
                            .foregroundStyle(.secondary)
                    }
                }
            } header: {
                Text(localization.L(L10n.Maintenance.archivesTitle))
            }
        }
    }

    private func groupRow(_ group: NexusArchiveGroup) -> some View {
        let installed = group.entries.first.flatMap { vm.scanStore.mods.mod(withUniqueId: $0.uniqueId) }
        return DisclosureGroup {
            ForEach(group.entries) { entry in
                LabeledContent {
                    HStack(spacing: AppDesign.Spacing.sm) {
                        Button(localization.L(L10n.Maintenance.archivesReinstall)) {
                            vm.reinstallFromArchive(entry)
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.small)

                        Button(localization.L(L10n.Maintenance.archivesDelete), role: .destructive) {
                            onDelete(entry)
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                    }
                } label: {
                    Text("\(entry.version) · \(SharedFormatters.bytes(entry.byteSize)) · "
                         + entry.timestamp.formatted(date: .abbreviated, time: .omitted))
                        .font(AppDesign.Font.monoCaption)
                        .foregroundStyle(.secondary)
                }
            }
        } label: {
            LabeledContent {
                if group.entries.count > 1 {
                    Text(String(format: localization.L(L10n.Maintenance.archivesVersions),
                                Int64(group.entries.count), SharedFormatters.bytes(group.totalBytes)))
                        .font(AppDesign.Font.footnote)
                        .foregroundStyle(.secondary)
                } else if let first = group.entries.first {
                    Text(SharedFormatters.bytes(first.byteSize))
                        .font(AppDesign.Font.footnote)
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                }
            } label: {
                HStack(spacing: AppDesign.Spacing.sm) {
                    Text(group.modName)
                        .font(AppDesign.Font.body(.medium))
                    if let installed {
                        Button {
                            vm.navigationStore.openModDetail(folderName: installed.folderName, door: .nexusUpdate)
                        } label: {
                            Image(systemName: AppDesign.openDetailSymbol)
                        }
                        .buttonStyle(.borderless)
                        .help(localization.L(L10n.Health.actionOpenMod))
                    }
                }
            }
        }
    }
}
