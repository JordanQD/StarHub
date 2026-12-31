import SwiftUI

/// App Store–style single-page detail view for an installed mod.
/// Config and Translation open as native secondary pages (`<` back button);
/// Health & Management open on demand as native macOS `Form(.grouped)` sheets.
struct ModDetailView: View {
    @Binding var sidebarVisibility: NavigationSplitViewVisibility
    var vm: StarHubViewModel
    @ObservedObject var localization: LocalizationStore
    let mod: ModItem
    @ObservedObject private var keybindScanService: KeybindScanService

    init(vm: StarHubViewModel, localization: LocalizationStore, mod: ModItem,
         sidebarVisibility: Binding<NavigationSplitViewVisibility>? = nil) {
        self.localization = localization
        self.vm = vm
        self.mod = mod
        self.keybindScanService = vm.keybindScanService
        self._sidebarVisibility = sidebarVisibility ?? .constant(.all)
    }

    @State private var pendingActivation: ModItem?
    @State private var pendingConflict: ConflictActivation?
    @State private var showReportConflict = false
    @State private var reportConflictTargetFolder: String?
    @State private var reportConflictNote: String = ""
    @State private var showDeleteConfirm = false

    @State private var showManagementSheet = false
    @State private var showHealthSheet = false

    @State private var backupTranslation: TranslationBackupFinder.Found?
    @State private var unloadableLocaleFiles: [I18nLocaleResolver.UnloadableLocaleFile] = []

    @State private var storeRaw: ModDetailRaw?
    @State private var byAuthorRecs: [NexusModCardSummary] = []
    @State private var similarRecs: [NexusModCardSummary] = []
    @State private var expandLanguages = false

    private var hasTranslationEntry: Bool {
        !live.languages.isEmpty || backupTranslation != nil || !unloadableLocaleFiles.isEmpty
    }

    private var isTopLevel: Bool {
        vm.scanStore.mods.contains { $0.folderName == mod.folderName }
    }

    private var live: ModItem {
        vm.scanStore.mods.first { $0.folderName == mod.folderName } ?? mod
    }

    private var parentPack: ModItem? {
        guard !isTopLevel else { return nil }
        return vm.scanStore.mods.first { pack in
            pack.children?.contains { $0.folderName == mod.folderName } ?? false
        }
    }

    private var hasAnyBanner: Bool {
        MaliciousModBanner.hit(for: live, in: vm) != nil
            || vm.anomaly(for: live) != nil
            || PendingModUpdates.current(vm).pending(for: live) != nil
            || vm.compatibilityWarning(for: live) != nil
    }

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(spacing: 0) {
                    appStoreHeroBanner(proxy: proxy)
                        .id(ModDetailAnchor.top)

                    if hasAnyBanner {
                        exceptionBanners
                    }

                    overviewStoreContent
                        .padding(.top, 20)
                        .padding(.bottom, 32)
                }
            }
            .coordinateSpace(name: "localDetailScroll")
        }
        .background(AppDesign.Color.windowBg)
        .compatibilityGate(vm: vm, pending: $pendingActivation) { target in
            vm.toggleMod(target)
        }
        .conflictActivationGate(vm: vm, pending: $pendingConflict) { target in
            vm.toggleMod(target)
        }
        .confirmationDialog(
            String(format: localization.L(L10n.Mods.deleteConfirmTitle), mod.name),
            isPresented: $showDeleteConfirm,
            titleVisibility: .visible
        ) {
            Button(localization.L(L10n.Mods.deleteMod), role: .destructive) {
                vm.deleteMod(mod)
                vm.navigationStore.setViewingModDetail(nil)
            }
            Button(localization.L(L10n.Saves.cancel), role: .cancel) { }
        } message: {
            Text(mod.isGroup
                 ? localization.L(L10n.Mods.deleteConfirmPack)
                 : localization.L(L10n.Mods.deleteConfirmMessage))
        }
        .toolbar {
            if isTopLevel {
                ToolbarItemGroup {
                    if !live.isGroup && live.hasConfigFile {
                        Button {
                            vm.navigationStore.setEditingModConfig(live)
                        } label: {
                            Label(localization.L(L10n.Settings.configModSettings), systemImage: "slider.horizontal.3")
                        }
                        .help(localization.L(L10n.Settings.configModSettings))
                    }

                    Button {
                        showManagementSheet = true
                    } label: {
                        Label(localization.L(L10n.Mods.tabManagement),
                              systemImage: "slider.horizontal.2.square.on.square")
                    }
                    .help(localization.L(L10n.Mods.tabManagement))

                    moreActionsMenu
                }
            }

            if let url = URL(string: vm.nexusLink(for: mod)), !vm.nexusLink(for: mod).isEmpty {
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        NSWorkspace.shared.open(url)
                    } label: {
                        Text(localization.L(L10n.ModStoreDetail.openNexus))
                            .padding(.horizontal, 6)
                    }
                    .buttonStyle(.borderedProminent)
                }

                ToolbarItem(placement: .automatic) {
                    ShareLink(item: url)
                        .help(localization.L(L10n.ModStoreDetail.website))
                }
            }
        }
        .sheet(isPresented: $showManagementSheet) {
            ModDetailManagementSheet(vm: vm, localization: localization, mod: mod, live: live)
        }
        .sheet(isPresented: $showHealthSheet) {
            ModDetailHealthSheet(vm: vm, localization: localization, mod: mod, live: live,
                                 keybindScanService: keybindScanService)
        }
        .sheet(isPresented: $showReportConflict) {
            ReportConflictSheet(vm: vm, localization: localization, modFolderName: mod.folderName,
                                target: $reportConflictTargetFolder, note: $reportConflictNote,
                                close: { showReportConflict = false })
        }
        .task {
            consumePendingNavigation()
            unloadableLocaleFiles = await vm.unloadableLocaleFiles(for: mod)
            await loadStoreMetadata()
            guard !vm.activeTranslationLanguage.matchesModLanguages(mod.languages) else { return }
            backupTranslation = await vm.backupTranslation(for: mod)
        }
    }

    // MARK: - Exception-Driven Banners

    @ViewBuilder
    private var exceptionBanners: some View {
        VStack(spacing: 10) {
            MaliciousModBanner(vm: vm, localization: localization, mod: live)

            if let anomaly = vm.anomaly(for: live) {
                ModAnomalyBanner(anomaly: anomaly, vm: vm, localization: localization) {
                    showHealthSheet = true
                }
            }

            if let pending = PendingModUpdates.current(vm).pending(for: live) {
                ModUpdateBanner(pending: pending, vm: vm, localization: localization)
            }

            CompatibilityBanner(vm: vm, localization: localization, mod: live)
        }
        .padding(.horizontal, 32)
        .padding(.top, 16)
    }

    // MARK: - App Store Hero + Metric Strip

    private func appStoreHeroBanner(proxy: ScrollViewProxy) -> some View {
        let localLangs = live.languages
        let nexusLangs = storeRaw?.extractedLanguages ?? []
        let effectiveLangs = !localLangs.isEmpty ? localLangs : nexusLangs
        let primaryLang = effectiveLangs.first.map { String($0.prefix(2)).uppercased() } ?? "EN"
        let authorName = storeRaw?.author ?? (mod.author == "Unknown" ? "" : mod.author)
        let sizeBytes = vm.sizeOnDisk(of: live) ?? storeRaw?.fileSizeKB.map { Int64($0) * 1024 }
        let subtitle = storeRaw?.summary ?? (mod.description.isEmpty ? heroSubtitle : mod.description)

        return VStack(spacing: 0) {
            ModDetailHeroSection(
                title: mod.name,
                subtitle: subtitle,
                coverURL: heroPictureURL,
                thumbnailURL: heroPictureURL,
                titleAccessory: {
                    if isTopLevel {
                        Toggle(localization.L(live.isEnabled ? L10n.ModStoreDetail.enabledAction
                                                             : L10n.ModStoreDetail.disabledAction),
                               isOn: Binding(
                                get: { live.isEnabled },
                                set: { newValue in
                                    guard newValue != live.isEnabled else { return }
                                    toggleLiveMod()
                                }
                               ))
                        .labelsHidden()
                        .toggleStyle(.switch)
                        .tint(AppDesign.Color.installed)
                        .disabled(vm.pendingToggleFolder == mod.folderName)
                    }
                }
            ) {
                if let pack = parentPack {
                    Button {
                        vm.navigationStore.setViewingModDetail(pack)
                    } label: {
                        Label(String(format: localization.L(L10n.Mods.backToPack), pack.name),
                              systemImage: "chevron.backward")
                    }
                    .buttonStyle(.bordered)
                    .buttonBorderShape(.capsule)
                    .padding(.top, 4)
                }
            }

            ModDetailMetricStrip(
                endorsements: storeRaw?.endorsements ?? vm.modExtra(for: mod)?.endorsements,
                adultContent: storeRaw?.adultContent ?? false,
                downloads: storeRaw?.downloads,
                author: authorName,
                primaryLanguageCode: primaryLang,
                extraLanguageCount: max(effectiveLangs.count - 1, 0),
                sizeBytes: sizeBytes,
                localization: localization
            ) { target in
                handleLocalMetricTap(target, proxy: proxy)
            }
        }
    }

    private var moreActionsMenu: some View {
        Menu {
            if hasTranslationEntry {
                Button {
                    vm.navigationStore.editingModTranslation = live
                } label: {
                    Label(localization.L(L10n.Mods.diffTab), systemImage: "character.book.closed")
                }
            }

            Button {
                showHealthSheet = true
            } label: {
                Label(localization.L(L10n.Mods.tabHealth), systemImage: "heart.text.square")
            }

            Divider()

            Button {
                let folder = URL(fileURLWithPath: (vm.gameDir as NSString).appendingPathComponent("Mods"))
                    .appendingPathComponent(live.physicalFolderName)
                NSWorkspace.shared.open(folder)
            } label: {
                Label(localization.L(L10n.Mods.revealInFinder), systemImage: "folder")
            }

            Button {
                vm.navigationStore.openBackups(for: live.folderName)
            } label: {
                Label(localization.L(L10n.Mods.backupsOfMod), systemImage: "clock.arrow.circlepath")
            }

            Button {
                reportConflictTargetFolder = nil
                reportConflictNote = ""
                showReportConflict = true
            } label: {
                Label(localization.L(L10n.Conflicts.reportButton), systemImage: "exclamationmark.triangle")
            }

            if !(live.isStarHubProbe || live.isSmapiBundled) {
                Divider()
                Button(role: .destructive) {
                    showDeleteConfirm = true
                } label: {
                    Label(localization.L(L10n.Mods.deleteMod), systemImage: "trash")
                }
            }
        } label: {
            Label(localization.L(L10n.Mods.tabManagement), systemImage: "ellipsis.circle")
        }
    }

    // MARK: - Single-Page Store Content

    private var overviewStoreContent: some View {
        let link = vm.nexusLink(for: mod)
        let nexusURL = link.isEmpty ? nil : URL(string: link)
        let supportURL = link.isEmpty ? nil : URL(string: link + "?tab=bugs")
        let authorName = storeRaw?.author ?? (mod.author == "Unknown" ? "" : mod.author)
        let categoryName = vm.category(for: mod)?.localizedName(localization.L)
            ?? storeRaw?.categoryName
            ?? localization.L(L10n.ModTag.key(for: vm.inferredTagKey(for: mod)))
        let sizeBytes = vm.sizeOnDisk(of: live) ?? storeRaw?.fileSizeKB.map { Int64($0) * 1024 }
        let localLangs = live.languages
        let nexusLangs = storeRaw?.extractedLanguages ?? []
        let allLangs = !localLangs.isEmpty ? localLangs : nexusLangs
        let compatTags = storeRaw?.extractedCompatibilityTags ?? []
        let descriptionText = storeRaw?.description ?? mod.description
        let changelogEntries = storeRaw?.parsedChangelogEntries ?? []
        let screenshots = storeRaw?.extractedScreenshots ?? (heroPictureURL.map { [$0] } ?? [])
        let installedIds = Set(vm.scanStore.mods.flattenedMods.compactMap { Int(vm.resolvedNexusModId(for: $0)) })

        return VStack(alignment: .leading, spacing: 26) {
            if mod.isGroup {
                packContentsSection
                    .padding(.horizontal, 32)
            }

            ModUpdateDeltaSection(vm: vm, localization: localization, mod: mod,
                                  onOpenConfig: { vm.navigationStore.setEditingModConfig(mod) },
                                  onOpenTranslation: {
                                      vm.navigationStore.pendingTranslationDiffFilter = .state(.missing)
                                      vm.navigationStore.editingModTranslation = live
                                  })
                .padding(.horizontal, 32)

            if !changelogEntries.isEmpty {
                ModDetailWhatsNewSection(
                    entries: changelogEntries,
                    fallbackVersion: vm.displayVersion(for: mod),
                    fallbackDate: storeRaw?.updatedAt ?? vm.nexusLastUpdated(for: mod),
                    localization: localization
                )
                .id(ModDetailAnchor.whatsNew)
                Divider().padding(.horizontal, 32)
            }

            if !screenshots.isEmpty {
                ModDetailScreenshotGallery(urls: screenshots, localization: localization)
                    .id(ModDetailAnchor.screenshots)
                Divider().padding(.horizontal, 32)
            }

            ModDetailDescriptionSection(
                descriptionText: descriptionText,
                author: authorName,
                nexusURL: nexusURL,
                supportURL: supportURL,
                vm: vm,
                localization: localization
            )
            .id(ModDetailAnchor.description)

            Divider().padding(.horizontal, 32)

            ModDetailInfoGrid(
                provider: authorName,
                sizeBytes: sizeBytes,
                category: categoryName,
                compatibilitySummary: compatTags.first ?? "SMAPI",
                compatibilityDetails: compatTags,
                languages: allLangs,
                adultContent: storeRaw?.adultContent ?? false,
                identifierText: live.uniqueId.isEmpty ? live.folderName : live.uniqueId,
                expandLanguages: $expandLanguages,
                localization: localization
            )
            .id(ModDetailAnchor.information)

            if isTopLevel {
                SupplementSection(vm: vm, localization: localization, mod: live)
                    .padding(.horizontal, 32)
                    .padding(.top, -14)
            }

            if !byAuthorRecs.isEmpty || !similarRecs.isEmpty {
                Divider().padding(.horizontal, 32)
                ModDetailRecommendationsSection(
                    authorName: storeRaw?.uploaderName ?? authorName,
                    byAuthor: byAuthorRecs,
                    similar: similarRecs,
                    installedModIds: installedIds,
                    localization: localization
                ) { card in
                    vm.navigationStore.setViewingOnlineMod(card.asSearchHit())
                }
                .id(ModDetailAnchor.recommendations)
            }
        }
    }

    // MARK: - Pack Contents

    @ViewBuilder
    private var packContentsSection: some View {
        if let children = mod.children, !children.isEmpty {
            VStack(alignment: .leading, spacing: AppDesign.Spacing.sm) {
                Text(String(format: localization.L(L10n.Mods.detailPackContents), children.count))
                    .font(.headline)
                VStack(spacing: 6) {
                    ForEach(children) { child in
                        Button {
                            vm.navigationStore.setViewingModDetail(child)
                        } label: {
                            HStack(spacing: 10) {
                                Circle()
                                    .fill(child.isEnabled ? AppDesign.Color.installed : Color.secondary.opacity(0.35))
                                    .frame(width: 7, height: 7)
                                Text(child.name).font(AppDesign.Font.body)
                                Spacer()
                                if !child.version.isEmpty, child.version != "Unknown" {
                                    Text("v\(child.version)")
                                        .font(AppDesign.Font.monoFootnote)
                                        .foregroundStyle(.secondary)
                                }
                            }
                            .padding(.vertical, 3)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .contentShape(.rect)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(AppDesign.Spacing.md)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.primary.opacity(0.04))
                .clipShape(RoundedRectangle(cornerRadius: 8))
            }
        }
    }

    // MARK: - Helpers

    private var heroSubtitle: String {
        let version = String(format: localization.L(L10n.Mods.versionPrefix), vm.displayVersion(for: mod))
        if !mod.isGroup, !mod.author.isEmpty, mod.author != "Unknown" {
            return "\(version) · \(mod.author)"
        }
        return version
    }

    private var heroPictureURL: URL? {
        if mod.isStarHubProbe,
           let local = Bundle.main.url(forResource: "nexus_cover_final", withExtension: "png") {
            return local
        }
        guard let extra = vm.modExtra(for: mod), !extra.pictureUrl.isEmpty else { return nil }
        return URL(string: extra.pictureUrl)
    }

    private func toggleLiveMod() {
        if !live.isEnabled {
            if vm.activationWarning(for: live) != nil {
                pendingActivation = live
                return
            }
            if let other = vm.conflictWarning(for: live) {
                pendingConflict = ConflictActivation(mod: live, other: other)
                return
            }
        }
        vm.toggleMod(live)
    }

    private func handleLocalMetricTap(_ target: ModDetailMetricTarget, proxy: ScrollViewProxy) {
        let link = vm.nexusLink(for: mod)
        switch target {
        case .nexusPage:
            if let url = URL(string: link), !link.isEmpty { NSWorkspace.shared.open(url) }
        case .nexusFiles:
            if let url = URL(string: link + "?tab=files"), !link.isEmpty { NSWorkspace.shared.open(url) }
        case .authorRecommendations:
            withAnimation(.easeInOut(duration: 0.25)) {
                proxy.scrollTo(ModDetailAnchor.recommendations, anchor: .top)
            }
        case .languages:
            if hasTranslationEntry {
                vm.navigationStore.editingModTranslation = live
            } else {
                withAnimation(.easeInOut(duration: 0.25)) {
                    proxy.scrollTo(ModDetailAnchor.information, anchor: .top)
                }
            }
        case .information:
            withAnimation(.easeInOut(duration: 0.25)) {
                proxy.scrollTo(ModDetailAnchor.information, anchor: .top)
            }
        }
    }

    private func consumePendingNavigation() {
        if let tab = vm.navigationStore.pendingDetailTab {
            vm.navigationStore.pendingDetailTab = nil
            switch tab {
            case .health, .dependencies:
                showHealthSheet = true
            case .management:
                showManagementSheet = true
            case .translation:
                vm.navigationStore.editingModTranslation = live
            case .overview, .history:
                break
            }
        }
        if vm.navigationStore.pendingTranslationFocus == mod.folderName {
            vm.navigationStore.pendingTranslationFocus = nil
            let lang = vm.activeTranslationLanguage
            if lang.matchesModLanguages(mod.languages) || mod.languages.contains("en") {
                vm.navigationStore.editingModTranslation = live
            }
        }
    }

    private func loadStoreMetadata() async {
        guard let nexusId = Int(vm.resolvedNexusModId(for: live)), nexusId > 0 else { return }
        if let cached = ModDetailCache.load(modId: nexusId) {
            storeRaw = cached
        }
        if storeRaw?.downloads == nil || storeRaw?.uploaderId == nil {
            if let fresh = await NexusSearchClient.fetchModDetail(modId: nexusId) {
                storeRaw = fresh
            }
        }
        let recs = await NexusSearchClient.fetchRecommendations(
            uploaderId: storeRaw?.uploaderId,
            categoryName: storeRaw?.categoryName,
            excludingModId: nexusId
        )
        byAuthorRecs = recs.byAuthor
        similarRecs = recs.similar
    }
}
