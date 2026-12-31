import SwiftUI

/// Native macOS Sheet for AI batch pre-translation of a mod's untranslated keys:
/// header bar + recap / live progress / completion report + standard `.bar` footer.
struct TranslationBatchView: View {
    var vm: StarHubViewModel
    @ObservedObject var localization: LocalizationStore
    let mod: ModItem
    let locale: String
    let rows: [TranslationCoverage.DiffRow]
    let onClose: () -> Void

    @State private var started = false

    private var eligible: [TranslationCoverage.DiffRow] {
        TranslationBatchPlanner.eligibleRows(rows)
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(localization.L(L10n.Mods.translationBatchButton))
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

            ScrollView {
                VStack(alignment: .leading, spacing: AppDesign.Spacing.md) {
                    if !started {
                        Text(String(format: localization.L(L10n.Mods.translationBatchRecap),
                                    Int64(eligible.count), engineName))
                            .font(.callout)
                            .foregroundStyle(.primary)
                            .fixedSize(horizontal: false, vertical: true)
                    } else if let report = vm.batchReport {
                        reportContent(report)
                    } else if let progress = vm.batchProgress {
                        VStack(alignment: .leading, spacing: AppDesign.Spacing.sm) {
                            ProgressView(value: Double(progress.done), total: Double(max(progress.total, 1)))
                            Text(String(format: localization.L(L10n.Mods.translationBatchProgress),
                                        Int64(progress.done), Int64(progress.total)))
                                .font(.caption.monospacedDigit())
                                .foregroundStyle(.secondary)
                        }
                    } else {
                        HStack(spacing: AppDesign.Spacing.sm) {
                            ProgressView().controlSize(.small)
                            Text(localization.L(L10n.Mods.translationEditorPretranslating))
                                .font(.callout)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                .padding(AppDesign.Spacing.xl)
                .frame(maxWidth: .infinity, alignment: .leading)
            }

            Divider()
            footerBar
                .padding(.horizontal, AppDesign.Spacing.xl)
                .padding(.vertical, AppDesign.Spacing.md)
                .background(.bar)
        }
        .frame(minWidth: 440, idealWidth: 480, minHeight: 200, idealHeight: 240)
    }

    @ViewBuilder
    private var footerBar: some View {
        HStack {
            Spacer()
            if !started {
                Button(localization.L(L10n.Saves.cancel)) { onClose() }
                    .keyboardShortcut(.cancelAction)
                Button(localization.L(L10n.Mods.translationBatchButton)) {
                    started = true
                    vm.startBatch(mod: mod, locale: locale, rows: rows)
                }
                .buttonStyle(.borderedProminent)
                .keyboardShortcut(.defaultAction)
                .disabled(eligible.isEmpty)
            } else if vm.batchReport != nil {
                Button(localization.L(L10n.Main.close)) { onClose() }
                    .buttonStyle(.borderedProminent)
                    .keyboardShortcut(.defaultAction)
            } else if vm.batchProgress != nil {
                Button(localization.L(L10n.Mods.translationBatchCancel)) {
                    vm.cancelBatch()
                }
                .keyboardShortcut(.cancelAction)
            } else {
                Button(localization.L(L10n.Saves.cancel)) { onClose() }
                    .keyboardShortcut(.cancelAction)
            }
        }
    }

    @ViewBuilder
    private func reportContent(_ report: StarHubViewModel.BatchReport) -> some View {
        Text(String(format: localization.L(L10n.Mods.translationBatchReport),
                    Int64(report.translated), Int64(report.refusedRowIDs.count),
                    Int64(report.errors)))
            .font(.callout)
            .fixedSize(horizontal: false, vertical: true)
        if report.softGlossaryIgnored > 0 {
            Text(String(format: localization.L(L10n.Mods.translationBatchSoftIgnored),
                        Int64(report.softGlossaryIgnored)))
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        if report.translatedByFallback > 0 {
            Text(String(format: localization.L(L10n.Mods.translationBatchFallback),
                        Int64(report.translatedByFallback)))
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        if let stop = report.fallbackStop {
            Text(localization.L(batchStopMessage(stop)))
                .font(.caption)
                .foregroundStyle(.orange)
                .fixedSize(horizontal: false, vertical: true)
        }
        if !report.refusedRowIDs.isEmpty {
            VStack(alignment: .leading, spacing: 2) {
                ForEach(report.refusedRowIDs.prefix(20), id: \.self) { id in
                    Text(id)
                        .font(.system(size: 11, design: .monospaced))
                        .foregroundStyle(.secondary)
                }
                if report.refusedRowIDs.count > 20 {
                    Text("…")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }

    private func batchStopMessage(_ stop: StarHubViewModel.BatchReport.FallbackStop) -> String {
        switch stop {
        case .quotaExhausted: L10n.Mods.translationBatchQuota
        case .rateLimited: L10n.Mods.translationBatchRateLimited
        case .unauthorized: L10n.Mods.translationBatchUnauthorized
        }
    }

    private var engineName: String {
        let model = UserDefaults.standard.string(forKey: UDKey.localAIModel) ?? ""
        guard vm.isLocalAIConfigured, !model.isEmpty else { return "DeepL" }
        guard vm.isFallbackEnabled else { return model }
        return String(format: localization.L(L10n.Mods.translationBatchEngineBoth), model)
    }
}
