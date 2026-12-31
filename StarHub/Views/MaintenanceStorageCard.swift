import SwiftUI

/// Native macOS System Settings Storage-style `Form` sections for backup disk usage
/// and space-freeing retention controls.
struct MaintenanceStorageCard: View {
    let report: MaintenanceInventory.Report
    @ObservedObject var localization: LocalizationStore
    let onPurge: (_ keepPerMod: Int, _ doomed: Int, _ freedBytes: Int64) -> Void
    var onCleanStale: (() -> Void)? = nil
    var openBackups: (BackupsSegment) -> Void = { _ in }

    private static let installTint = AppDesign.Color.accent
    private static let configTint = AppDesign.Color.accent.opacity(0.4)

    @State private var keep = 1

    var body: some View {
        Section(localization.L(L10n.Maintenance.total)) {
            VStack(alignment: .leading, spacing: AppDesign.Spacing.sm) {
                LabeledContent(localization.L(L10n.Maintenance.total)) {
                    Text(SharedFormatters.bytes(report.totalBytes))
                        .font(.headline)
                        .monospacedDigit()
                }
                if report.backupBytes + report.configBackupBytes > 0 {
                    bar
                }
            }
            .padding(.vertical, 2)

            breakdownRow(
                localization.L(L10n.Maintenance.installBackups),
                "\(report.backups.count) · \(SharedFormatters.bytes(report.backupBytes))",
                dot: Self.installTint,
                open: .install
            )

            breakdownRow(
                localization.L(L10n.Maintenance.configBackups),
                "\(report.configBackupCount) · \(SharedFormatters.bytes(report.configBackupBytes))",
                dot: Self.configTint,
                open: .config
            )

            if !report.orphanSessions.isEmpty {
                LabeledContent(localization.L(L10n.Maintenance.orphanSessions)) {
                    Text("\(report.orphanSessions.count)")
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                }
            }

            if !report.stalePreferenceKeys.isEmpty {
                LabeledContent(localization.L(L10n.Maintenance.staleKeys)) {
                    Text("\(report.stalePreferenceKeys.count)")
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                }
            }

            if (!report.orphanSessions.isEmpty || !report.stalePreferenceKeys.isEmpty),
               let onCleanStale {
                LabeledContent(localization.L(L10n.Maintenance.cleanTitle)) {
                    Button(localization.L(L10n.Maintenance.actionClean), action: onCleanStale)
                        .buttonStyle(.bordered)
                }
            }
        }

        Section {
            let crans = [1, 3, 5].filter { report.freedBytes(keepPerMod: $0) > 0 }
            if let chosen = crans.contains(keep) ? keep : crans.first {
                Picker(localization.L(L10n.Maintenance.keepPicker),
                       selection: Binding(get: { chosen }, set: { keep = $0 })) {
                    ForEach(crans, id: \.self) { cran in
                        Text(String(format: localization.L(L10n.Maintenance.keepPerMod),
                                    cran, SharedFormatters.bytes(report.freedBytes(keepPerMod: cran))))
                            .tag(cran)
                    }
                }
                .pickerStyle(.menu)

                LabeledContent(localization.L(L10n.Maintenance.freeSpaceTitle)) {
                    Button(String(format: localization.L(L10n.Maintenance.trashChosen),
                                  SharedFormatters.bytes(report.freedBytes(keepPerMod: chosen)))) {
                        let plan = MaintenanceInventory.plan(keepPerMod: chosen, entries: report.backups,
                                                             protections: report.protections)
                        onPurge(chosen, plan.doomed.count, plan.freedBytes)
                    }
                    .buttonStyle(.bordered)
                }
            } else {
                Label(localization.L(L10n.Maintenance.nothingToFree), systemImage: "checkmark.circle")
                    .foregroundStyle(.secondary)
            }
        } header: {
            Text(localization.L(L10n.Maintenance.freeSpaceTitle))
        } footer: {
            Text(localization.L(L10n.Maintenance.trashHint))
        }
    }

    private var bar: some View {
        let total = max(report.backupBytes + report.configBackupBytes, 1)
        return GeometryReader { proxy in
            HStack(spacing: report.backupBytes > 0 && report.configBackupBytes > 0 ? 2 : 0) {
                Self.installTint
                    .frame(width: proxy.size.width * CGFloat(report.backupBytes) / CGFloat(total))
                Self.configTint
            }
            .clipShape(Capsule())
        }
        .frame(height: 6)
        .accessibilityHidden(true)
    }

    private func breakdownRow(_ label: String, _ value: String, dot: Color,
                              open segment: BackupsSegment) -> some View {
        Button { openBackups(segment) } label: {
            LabeledContent {
                HStack(spacing: AppDesign.Spacing.xs) {
                    Text(value)
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                    Image(systemName: "chevron.right")
                        .font(AppDesign.Font.iconXS)
                        .foregroundStyle(.tertiary)
                }
            } label: {
                HStack(spacing: AppDesign.Spacing.sm) {
                    Circle()
                        .fill(dot)
                        .frame(width: 8, height: 8)
                        .accessibilityHidden(true)
                    Text(label)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .pointingHandCursor()
    }
}
