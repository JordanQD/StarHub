import SwiftUI

/// Native macOS Sheet comparing a backed-up `config.json` against the current file.
struct ConfigBackupCompareSheet: View {
    @ObservedObject var localization: LocalizationStore
    let version: ConfigBackupBrowser.Version
    let currentURL: URL?
    @Environment(\.dismiss) private var dismiss
    @State private var outcome: ConfigBackupComparison.Outcome?

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(String(format: localization.L(L10n.ModConfigBackups.compareTitle),
                                version.item.modDisplayName, version.backup.formattedDate))
                        .font(.headline)
                        .accessibilityAddTraits(.isHeader)
                    Text(localization.L(L10n.ModConfigBackups.compareNote))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer()
            }
            .padding(.horizontal, AppDesign.Spacing.xl)
            .padding(.vertical, AppDesign.Spacing.md)
            .background(.bar)
            Divider()

            switch outcome {
            case nil:
                ProgressView()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            case .missing:
                ContentUnavailableView {
                    Label(localization.L(L10n.ModConfigBackups.compareMissing), systemImage: "doc.questionmark")
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            case .unparseable:
                ContentUnavailableView {
                    Label(localization.L(L10n.ModConfigBackups.compareUnparseable), systemImage: "exclamationmark.triangle")
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            case .identical:
                ContentUnavailableView {
                    Label(localization.L(L10n.ModConfigBackups.compareIdentical), systemImage: "checkmark.circle")
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            case .differs(let diffs):
                ConfigDiffList(localization: localization, diffs: diffs,
                               nameA: localization.L(L10n.ModConfigBackups.sideBackup),
                               nameB: localization.L(L10n.ModConfigBackups.sideCurrent))
            }

            Divider()
            HStack {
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
        .frame(minWidth: 680, idealWidth: 720, minHeight: 480, idealHeight: 540)
        .task {
            let folder = version.item.modFolderName, id = version.backup.id, current = currentURL
            outcome = await Task.detached(priority: .userInitiated) {
                let backupURL = ModConfigBackupManager.shared.backedUpFiles(named: "config.json", forMod: folder)
                    .first { $0.backup.id == id }?.url
                return ConfigBackupComparison.compare(backup: Self.text(backupURL), current: Self.text(current))
            }.value
        }
    }

    nonisolated private static func text(_ url: URL?) -> String? {
        guard let url else { return nil }
        do { return try String(contentsOf: url, encoding: .utf8) } catch { return nil }
    }
}
