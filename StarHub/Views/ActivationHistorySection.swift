import SwiftUI

struct ActivationHistorySheet: View {
    var viewModel: StarHubViewModel
    @ObservedObject var localization: LocalizationStore
    @Binding var isPresented: Bool

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text(localization.L(L10n.Mods.tabHistory))
                    .font(.headline)
                    .accessibilityAddTraits(.isHeader)
                Spacer()
            }
            .padding(.horizontal, AppDesign.Spacing.xl)
            .padding(.vertical, AppDesign.Spacing.md)
            .background(.bar)

            Divider()

            ActivationHistorySection(viewModel: viewModel, localization: localization)

            Divider()

            HStack {
                Spacer()
                Button(localization.L(L10n.Main.close)) { isPresented = false }
                    .keyboardShortcut(.cancelAction)
            }
            .padding(.horizontal, AppDesign.Spacing.xl)
            .padding(.vertical, AppDesign.Spacing.md)
            .background(.bar)
        }
        .frame(minWidth: 520, idealWidth: 560, minHeight: 400, idealHeight: 460)
    }
}

struct ActivationHistorySection: View {
    var viewModel: StarHubViewModel
    @ObservedObject var localization: LocalizationStore
    @ObservedObject private var bisection: BisectionRunner
    @State private var showsAll = false
    @State private var pendingRestore: PendingRestore?

    private struct PendingRestore {
        let snapshot: ActivationSnapshot
        let enabling: Int
        let pausing: Int
    }

    private static let collapsedCount = 10

    init(viewModel: StarHubViewModel, localization: LocalizationStore) {
        self.viewModel = viewModel
        self.localization = localization
        self.bisection = viewModel.bisection
    }

    var body: some View {
        let snapshots = viewModel.activationHistory.snapshots

        Group {
            if snapshots.isEmpty && blocking == nil && viewModel.activationHistory.failure == nil {
                ContentUnavailableView(
                    localization.L(L10n.ActivationHistory.empty),
                    systemImage: "clock.arrow.circlepath"
                )
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                Form {
                    if let blocking {
                        Section {
                            Label(
                                String(format: localization.L(L10n.ActivationHistory.blocked), localization.name(of: blocking)),
                                systemImage: AppDesign.Status.warning.symbol
                            )
                            .foregroundStyle(AppDesign.Color.warning)
                        }
                    }

                    if let failure = viewModel.activationHistory.failure {
                        Section {
                            Label(
                                String(format: localization.L(L10n.ActivationHistory.writeFailed), failure),
                                systemImage: "exclamationmark.octagon.fill"
                            )
                            .foregroundStyle(AppDesign.Color.error)
                        }
                    }

                    Section {
                        if snapshots.isEmpty {
                            Text(localization.L(L10n.ActivationHistory.empty))
                                .foregroundStyle(.secondary)
                        } else {
                            let visible = showsAll ? snapshots : Array(snapshots.prefix(Self.collapsedCount))
                            ForEach(visible) { snapshot in
                                snapshotRow(snapshot)
                            }
                            if snapshots.count > Self.collapsedCount {
                                Button(localization.L(showsAll ? L10n.ActivationHistory.showLess
                                                               : L10n.ActivationHistory.showAll)) {
                                    showsAll.toggle()
                                }
                                .buttonStyle(.link)
                            }
                        }
                    } header: {
                        Text(localization.L(L10n.ActivationHistory.title))
                    }
                }
                .formStyle(.grouped)
            }
        }
        .confirmationDialog(confirmTitle, isPresented: Binding(
            get: { pendingRestore != nil },
            set: { if !$0 { pendingRestore = nil } }), titleVisibility: .visible) {
            Button(localization.L(L10n.ActivationHistory.confirmButton)) {
                if let pending = pendingRestore { viewModel.restoreActivation(pending.snapshot) }
                pendingRestore = nil
            }
            Button(localization.L(L10n.Profiles.cancel), role: .cancel) { pendingRestore = nil }
        } message: {
            Text(confirmMessage)
        }
    }

    private func snapshotRow(_ snapshot: ActivationSnapshot) -> some View {
        LabeledContent {
            Button(localization.L(L10n.ActivationHistory.restore)) {
                let moves = ActivationRestore.moves(to: snapshot, installed: viewModel.scanStore.mods)
                pendingRestore = PendingRestore(
                    snapshot: snapshot,
                    enabling: moves.filter { $0.direction == .enable }.count,
                    pausing: moves.filter { $0.direction == .disable }.count
                )
            }
            .buttonStyle(.bordered)
            .controlSize(.small)
            .disabled(viewModel.bulkToggleProgress != nil || viewModel.isApplyingProfile || blocking != nil)
            .help(blocking.map { String(format: localization.L(L10n.ActivationHistory.blocked),
                                        localization.name(of: $0)) }
                  ?? localization.L(L10n.ActivationHistory.restoreHelp))
        } label: {
            HStack(spacing: 10) {
                Button {
                    viewModel.activationHistory.setPinned(snapshot.id, !snapshot.pinned)
                } label: {
                    Image(systemName: snapshot.pinned ? "pin.fill" : "pin")
                        .foregroundStyle(snapshot.pinned ? Color.accentColor : .secondary)
                        .frame(width: 20, height: 20)
                        .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .help(localization.L(snapshot.pinned ? L10n.ActivationHistory.unpinHelp
                                                     : L10n.ActivationHistory.pinHelp))

                VStack(alignment: .leading, spacing: 2) {
                    Text(gestureLabel(snapshot))
                        .lineLimit(1)
                    Text(snapshot.takenAt.formatted(date: .abbreviated, time: .shortened)
                         + " · " + String(format: localization.L(L10n.ActivationHistory.activeCount),
                                          snapshot.enabledFolders.count))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }

    private var blocking: ModSetOperations.Operation? { viewModel.modSetOperations.blocking }

    private func gestureLabel(_ snapshot: ActivationSnapshot) -> String {
        let detail = snapshot.detail ?? ""
        switch snapshot.gesture {
        case .bulkEnable: return String(format: localization.L(L10n.ActivationHistory.gestureBulkEnable), detail)
        case .bulkDisable: return String(format: localization.L(L10n.ActivationHistory.gestureBulkDisable), detail)
        case .profile: return String(format: localization.L(L10n.ActivationHistory.gestureProfile), detail)
        case .restore: return localization.L(L10n.ActivationHistory.gestureRestore)
        case .bisection: return localization.L(L10n.ActivationHistory.gestureBisection)
        case .benchmark: return localization.L(L10n.ActivationHistory.gestureBenchmark)
        }
    }

    private var confirmTitle: String {
        guard let pending = pendingRestore else { return "" }
        return String(format: localization.L(L10n.ActivationHistory.confirmTitle),
                      pending.snapshot.takenAt.formatted(date: .abbreviated, time: .shortened))
    }

    private var confirmMessage: String {
        guard let pending = pendingRestore else { return "" }
        var message = String(format: localization.L(L10n.ActivationHistory.confirmMessage),
                             pending.enabling, pending.pausing)
        let profiles = viewModel.modProfiles
        let returning = profiles.first { $0.id == pending.snapshot.activeProfileId }
        let active = profiles.first { $0.id == viewModel.activeProfileId }
        if let active, active.id != returning?.id {
            message += "\n\n" + String(format: localization.L(L10n.ActivationHistory.leavesProfile), active.name)
        }
        if let returning {
            if returning.id != active?.id {
                message += "\n" + String(format: localization.L(L10n.ActivationHistory.reentersProfile), returning.name)
            }
        } else {
            message += "\n" + localization.L(L10n.ActivationHistory.configsUnchanged)
        }
        return message
    }
}
