import SwiftUI

/// macOS App Store–style Updates view:
/// Native window title + toolbar "Update All" & Refresh, two main sections
/// ("Available" & "Updated Recently") in a 2-column grid, and a window-wide
/// centered modal card for release notes ("more") hosted in `MainView`.
struct UpdatesView: View {
    var vm: StarHubTHViewModel
    @ObservedObject var localization: LocalizationStore

    @State private var recentDetails: [Int: ModDetailRaw] = [:]

    private static let recentLimit = 10

    var body: some View {
        let list = PendingUpdateList(vm)
        let hasActiveUpdates = !list.groups.active.isEmpty
        let hasUpdates = hasActiveUpdates || !list.groups.paused.isEmpty
        let error = vm.isCheckingNexusUpdates ? nil : vm.nexusCheckError
        let hasUpdateRecords = hasUpdates || !list.snoozed.isEmpty || !list.affirmed.isEmpty
        let recentMods = recentlyUpdatedMods(excluding: list.groups.active)
        let showEmptyState = !hasUpdateRecords && !vm.isCheckingNexusUpdates && error == nil

        BackToTopScrollView(localization) {
            LazyVStack(alignment: .leading, spacing: AppDesign.Spacing.xl) {
                if let error {
                    UpdateCheckFailureBanner(viewModel: vm, localization: localization,
                                             error: error, listIsStale: !vm.nexusUpdates.isEmpty)
                }

                if showEmptyState && recentMods.isEmpty && vm.unverifiableMods.isEmpty {
                    emptyState
                        .containerRelativeFrame(.vertical) { height, _ in height * 0.7 }
                } else {
                    if showEmptyState {
                        HStack(spacing: AppDesign.Spacing.sm) {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundStyle(AppDesign.Color.success)
                            Text(localization.L(L10n.Updates.allUpToDate))
                                .font(AppDesign.Font.body)
                                .foregroundStyle(.secondary)
                        }
                    } else {
                        NexusUpdateList(list: list, viewModel: vm, localization: localization,
                                        onShowNotes: { vm.navigationStore.presentedReleaseNotes = $0 })
                    }

                    if !recentMods.isEmpty {
                        recentlyUpdatedSection(recentMods)
                    }

                    if !vm.unverifiableMods.isEmpty {
                        UnverifiableModsSection(viewModel: vm, localization: localization)
                    }
                }
            }
            .padding(AppDesign.Spacing.xl)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .optionalSwipeActionsContainer()
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(AppDesign.Color.windowBg)
        .toolbar {
            if hasActiveUpdates {
                ToolbarItem(placement: .primaryAction) {
                    Button(localization.L(L10n.Updates.updateAll)) {
                        updateAll(list.groups.active)
                    }
                    .disabled(vm.isCheckingNexusUpdates)
                }
            }
            ToolbarItem(placement: .automatic) {
                UpdateCheckButton(vm: vm, localization: localization)
            }
        }
        .onAppear {
            vm.refreshAffirmedUpdates()
            loadCachedRecentDetails(recentMods)
        }
    }

    // MARK: - Recently Updated Section

    private func recentlyUpdatedMods(excluding active: [PendingUpdateRow]) -> [(mod: ModItem, date: Date)] {
        let activeFolders = Set(active.compactMap { $0.mod?.folderName })
        let dated = vm.scanStore.mods.compactMap { mod -> (mod: ModItem, date: Date)? in
            guard !activeFolders.contains(mod.folderName),
                  let date = mod.effectiveInstallDate else { return nil }
            return (mod, date)
        }
        return Array(dated.sorted { $0.date > $1.date }.prefix(Self.recentLimit))
    }

    private func recentlyUpdatedSection(_ items: [(mod: ModItem, date: Date)]) -> some View {
        VStack(alignment: .leading, spacing: AppDesign.Spacing.sm) {
            Text(localization.L(L10n.Updates.sectionRecent))
                .font(.title3.weight(.semibold))
                .accessibilityAddTraits(.isHeader)

            LazyVGrid(columns: [GridItem(.adaptive(minimum: 350), spacing: 24, alignment: .topLeading)],
                      alignment: .leading, spacing: 0) {
                ForEach(items, id: \.mod.id) { item in
                    let nexusId = ModGridCardValues.sharedNexusId(of: item.mod,
                                                                  effectiveId: { vm.effectiveNexusModId(for: $0) })
                        .flatMap(Int.init)
                    RecentlyUpdatedModCard(
                        mod: item.mod,
                        date: item.date,
                        detail: nexusId.flatMap { recentDetails[$0] },
                        vm: vm,
                        localization: localization,
                        onShowNotes: { vm.navigationStore.presentedReleaseNotes = $0 }
                    )
                }
            }
        }
    }

    private func loadCachedRecentDetails(_ items: [(mod: ModItem, date: Date)]) {
        for item in items {
            guard let idStr = ModGridCardValues.sharedNexusId(of: item.mod,
                                                              effectiveId: { vm.effectiveNexusModId(for: $0) }),
                  let id = Int(idStr),
                  recentDetails[id] == nil,
                  let cached = ModDetailCache.load(modId: id) else { continue }
            recentDetails[id] = cached
        }
    }

    // MARK: - Update All

    private func updateAll(_ rows: [PendingUpdateRow]) {
        for row in rows {
            let update = row.update
            if vm.hasConfirmedNexusPremium, let nexusID = update.updatePageID {
                vm.downloadModFromNexus(nexusId: nexusID)
            } else if let website = update.updateWebsite {
                if update.updatePageID != nil {
                    NexusWebLinks.openUpdateFiles(for: website.absoluteString)
                } else {
                    NSWorkspace.shared.open(website)
                }
            }
        }
    }
}

/// Native macOS sheet for reading full release notes (matches App Store:
/// dims entire window & deactivates sidebar selection natively, dismisses on
/// Escape or clicking outside the sheet).
struct ReleaseNotesSheet: View {
    let item: ReleaseNotesModalItem
    var vm: StarHubTHViewModel
    @ObservedObject var localization: LocalizationStore
    let onDismiss: () -> Void

    @State private var outsideClickMonitor: Any?

    var body: some View {
        VStack(alignment: .leading, spacing: AppDesign.Spacing.md) {
            ScrollView {
                DescriptionBlocksView(blocks: DescriptionBlockParser.parse(item.notes),
                                      vm: vm, localization: localization)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .frame(minHeight: 120, maxHeight: 340)

            if !item.version.isEmpty {
                Text(String(format: localization.L(L10n.Updates.versionLine), item.version))
                    .font(AppDesign.Font.footnote)
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
            }
        }
        .padding(24)
        .frame(width: 480)
        .background {
            Button("") { onDismiss() }
                .keyboardShortcut(.cancelAction)
                .opacity(0)
                .accessibilityHidden(true)
        }
        .onAppear {
            outsideClickMonitor = NSEvent.addLocalMonitorForEvents(matching: .leftMouseDown) { event in
                if let keyWindow = NSApp.keyWindow, event.window !== keyWindow {
                    onDismiss()
                    return nil
                }
                return event
            }
        }
        .onDisappear {
            if let monitor = outsideClickMonitor {
                NSEvent.removeMonitor(monitor)
                outsideClickMonitor = nil
            }
        }
    }
}
