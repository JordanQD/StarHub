import SwiftUI

/// Native macOS Sheet for key-by-key comparison and recovery of translation keys
/// from a backup file: `.bar` header + grouped diff list + standard `.bar` footer
/// (Cancel + prominent Recover button on the trailing side).
struct TranslationRecoveryDiffView: View {
    var vm: StarHubViewModel
    @ObservedObject var localization: LocalizationStore
    let file: RecoverableFile
    @Binding var isPresented: Bool

    @State private var diffs: [TranslationKeyDiff] = []
    @State private var selected: Set<String> = []

    private var recoverable: [TranslationKeyDiff] { diffs.filter { $0.kind == .onlyInBackup } }
    private var diverging: [TranslationKeyDiff] { diffs.filter { $0.kind == .valueDiffers } }
    private var extra: [TranslationKeyDiff] { diffs.filter { $0.kind == .onlyInInstalled } }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(String(format: localization.L(L10n.Recovery.diffTitle), file.modName, file.relativePath))
                        .font(.headline)
                        .accessibilityAddTraits(.isHeader)
                    Text(localization.L(L10n.Recovery.note))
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

            if diffs.isEmpty {
                ContentUnavailableView {
                    Label(localization.L(L10n.Recovery.diffNothing), systemImage: "checkmark.circle")
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollView {
                    LazyVStack(spacing: 0) {
                        if !recoverable.isEmpty {
                            header(localization.L(L10n.Recovery.diffOnlyInBackup), trailing: selectAllButton)
                            ForEach(recoverable) { diff in
                                selectableRow(diff)
                                Divider().padding(.leading, 20)
                            }
                        }
                        if !diverging.isEmpty {
                            header(localization.L(L10n.Recovery.diffValueDiffers))
                            ForEach(diverging) { diff in
                                comparisonRow(diff)
                                Divider().padding(.leading, 20)
                            }
                        }
                        if !extra.isEmpty {
                            header(localization.L(L10n.Recovery.diffOnlyInInstalled))
                            ForEach(extra) { diff in
                                readOnlyRow(key: diff.key, value: diff.installedValue ?? "")
                                Divider().padding(.leading, 20)
                            }
                        }
                    }
                }
            }

            Divider()

            HStack {
                Spacer()
                Button(localization.L(L10n.Saves.cancel)) {
                    isPresented = false
                }
                .keyboardShortcut(.cancelAction)

                Button(String(format: localization.L(L10n.Recovery.recoverKeys), Int64(selected.count))) {
                    vm.recoverTranslationKeys(recoverable.filter { selected.contains($0.key) },
                                              in: file)
                    isPresented = false
                }
                .buttonStyle(.borderedProminent)
                .keyboardShortcut(.defaultAction)
                .disabled(selected.isEmpty)
            }
            .padding(.horizontal, AppDesign.Spacing.xl)
            .padding(.vertical, AppDesign.Spacing.md)
            .background(.bar)
        }
        .frame(minWidth: 680, idealWidth: 720, minHeight: 480, idealHeight: 540)
        .onAppear {
            diffs = vm.translationDiff(for: file)
            selected = Set(recoverable.map(\.key))
        }
    }

    private var selectAllButton: some View {
        Button(localization.L(L10n.Recovery.selectAll)) {
            selected = selected.count == recoverable.count ? [] : Set(recoverable.map(\.key))
        }
        .buttonStyle(.link)
        .font(.caption)
    }

    private func header(_ title: String) -> some View {
        header(title, trailing: EmptyView())
    }

    private func header<Trailing: View>(_ title: String, trailing: Trailing) -> some View {
        HStack {
            Text(title)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
            Spacer()
            trailing
        }
        .padding(.horizontal, 20)
        .padding(.top, 14)
        .padding(.bottom, 6)
    }

    private func selectableRow(_ diff: TranslationKeyDiff) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Toggle(diff.key, isOn: Binding(
                get: { selected.contains(diff.key) },
                set: { isOn in
                    if isOn { selected.insert(diff.key) } else { selected.remove(diff.key) }
                }))
                .labelsHidden()
            VStack(alignment: .leading, spacing: 2) {
                Text(diff.key)
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundStyle(.secondary)
                Text(diff.backupValue ?? "")
                    .font(.callout)
                    .textSelection(.enabled)
            }
            Spacer()
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 8)
    }

    private func comparisonRow(_ diff: TranslationKeyDiff) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(diff.key)
                .font(.system(size: 11, design: .monospaced))
                .foregroundStyle(.secondary)
            HStack(alignment: .top, spacing: 12) {
                labelledValue(localization.L(L10n.Recovery.inBackup), diff.backupValue ?? "", color: .secondary)
                labelledValue(localization.L(L10n.Recovery.installed), diff.installedValue ?? "", color: .primary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 20)
        .padding(.vertical, 8)
    }

    private func readOnlyRow(key: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(key)
                .font(.system(size: 11, design: .monospaced))
                .foregroundStyle(.secondary)
            Text(value)
                .font(.callout)
                .textSelection(.enabled)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 20)
        .padding(.vertical, 8)
    }
}
