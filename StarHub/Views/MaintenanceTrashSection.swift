import SwiftUI

/// Native grouped `Form` section for the deleted-mods trash, using progressive
/// disclosure (`DisclosureGroup`) and keeping destructive batch actions out of section headers.
struct MaintenanceTrashSection: View {
    var viewModel: StarHubTHViewModel
    @ObservedObject var localization: LocalizationStore
    let onPurgeAll: (Int) -> Void
    let onPurgeEntry: (_ event: String, _ entry: String) -> Void

    var body: some View {
        if !viewModel.trashEvents.isEmpty {
            Section {
                ForEach(viewModel.trashEvents) { event in
                    eventRow(event)
                }

                LabeledContent(localization.L(L10n.Maintenance.trashSectionTitle)) {
                    Button(localization.L(L10n.Maintenance.trashPurgeAll), role: .destructive) {
                        onPurgeAll(viewModel.trashEvents.count)
                    }
                    .buttonStyle(.bordered)
                }
            } header: {
                Text(localization.L(L10n.Maintenance.trashSectionTitle))
            } footer: {
                Text(localization.L(L10n.Maintenance.trashHint2))
            }
        }
    }

    private func eventRow(_ event: ModTrash.Event) -> some View {
        DisclosureGroup {
            ForEach(event.entries, id: \.self) { entry in
                LabeledContent {
                    HStack(spacing: AppDesign.Spacing.sm) {
                        Button(localization.L(L10n.Maintenance.trashRestore)) {
                            viewModel.restoreTrashEntry(event: event.folderName, entry: entry)
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.small)

                        Button(localization.L(L10n.Maintenance.trashPurgeOne), role: .destructive) {
                            onPurgeEntry(event.folderName, entry)
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                    }
                } label: {
                    Text(entry)
                        .font(AppDesign.Font.monoCaption)
                        .lineLimit(1)
                        .truncationMode(.middle)
                }
            }

            if event.entries.count > 1 {
                HStack {
                    Spacer()
                    let title = String(format: localization.L(L10n.Maintenance.trashRestoreEvent),
                                       Int64(event.entries.count))
                    Button(title) {
                        viewModel.restoreTrashEvent(event.folderName)
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                }
            }
        } label: {
            LabeledContent {
                Text("\(event.entries.count)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
            } label: {
                Label(event.date.map {
                    $0.formatted(date: .abbreviated, time: .shortened)
                } ?? event.folderName, systemImage: "trash")
            }
        }
    }
}
