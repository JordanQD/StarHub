import SwiftUI

/// Unified macOS App Store–style detail view for online Nexus mods (pushed
/// in-place from Discovery or Recommendations). If the mod is already installed
/// locally, it seamlessly delegates to `ModDetailView` so local management
/// controls and tabs are immediately available.
struct OnlineModDetailView: View {
    var vm: StarHubTHViewModel
    @ObservedObject var localization: LocalizationStore
    let hit: NexusModSearch.Hit
    @Binding var sidebarVisibility: NavigationSplitViewVisibility

    @State private var raw: ModDetailRaw?
    @State private var isLoading = true
    @State private var byAuthor: [NexusModCardSummary] = []
    @State private var similar: [NexusModCardSummary] = []
    @State private var expandLanguages = false
    @State private var showStickyToolbar = false

    private var installedLocalMod: ModItem? {
        let targetId = String(hit.modId)
        return vm.scanStore.mods.flattenedMods.first { vm.resolvedNexusModId(for: $0) == targetId }
    }

    private var nexusPageURL: URL? {
        URL(string: "https://www.nexusmods.com/\(NexusRequestBuilder.gameDomain)/mods/\(hit.modId)")
    }

    private var nexusFilesURL: URL? {
        URL(string: "https://www.nexusmods.com/\(NexusRequestBuilder.gameDomain)/mods/\(hit.modId)?tab=files")
    }

    private var nexusSupportURL: URL? {
        URL(string: "https://www.nexusmods.com/\(NexusRequestBuilder.gameDomain)/mods/\(hit.modId)?tab=bugs")
    }

    private var installedModIds: Set<Int> {
        Set(vm.scanStore.mods.flattenedMods.compactMap { Int(vm.resolvedNexusModId(for: $0)) })
    }

    var body: some View {
        if let local = installedLocalMod {
            ModDetailView(vm: vm, localization: localization, mod: local,
                          sidebarVisibility: $sidebarVisibility)
        } else {
            onlineStoreBody
        }
    }

    private var onlineStoreBody: some View {
        let authorName = raw?.author ?? raw?.uploaderName ?? hit.uploader
        let categoryName = raw?.categoryName ?? hit.categoryName
        let languages = raw?.extractedLanguages ?? []
        let compatTags = raw?.extractedCompatibilityTags ?? []
        let sizeBytes: Int64? = raw?.fileSizeKB.map { Int64($0) * 1024 }
        let coverURL = raw?.pictureURL.flatMap(URL.init(string:)) ?? hit.thumbnailUrl.flatMap(URL.init(string:))
        let thumbURL = hit.thumbnailUrl.flatMap(URL.init(string:)) ?? coverURL

        return ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 26) {
                    ModDetailHeroSection(
                        title: hit.name,
                        subtitle: raw?.summary ?? hit.summary,
                        coverURL: coverURL,
                        thumbnailURL: thumbURL
                    ) {
                        primaryActionButton
                    }
                    .id(ModDetailAnchor.top)
                    .background(
                        GeometryReader { geo in
                            Color.clear
                                .onChange(of: geo.frame(in: .named("onlineDetailScroll")).maxY) { _, maxY in
                                    let shouldShow = maxY < 24
                                    if shouldShow != showStickyToolbar {
                                        withAnimation(.easeInOut(duration: 0.15)) {
                                            showStickyToolbar = shouldShow
                                        }
                                    }
                                }
                        }
                    )

                    ModDetailMetricStrip(
                        endorsements: raw?.endorsements ?? hit.endorsements,
                        adultContent: raw?.adultContent ?? hit.adultContent,
                        downloads: raw?.downloads,
                        author: authorName,
                        primaryLanguageCode: primaryLanguageCode(from: languages),
                        extraLanguageCount: max(languages.count - 1, 0),
                        sizeBytes: sizeBytes,
                        localization: localization
                    ) { target in
                        handleMetricTap(target, proxy: proxy)
                    }

                    if isLoading && raw == nil {
                        HStack {
                            Spacer()
                            ProgressView()
                            Spacer()
                        }
                        .padding(.vertical, 32)
                    } else if let raw {
                        let changelogEntries = raw.parsedChangelogEntries
                        if !changelogEntries.isEmpty {
                            ModDetailWhatsNewSection(
                                entries: changelogEntries,
                                fallbackVersion: raw.latestVersion ?? hit.version,
                                fallbackDate: raw.updatedAt ?? hit.updatedAt,
                                localization: localization
                            )
                            .id(ModDetailAnchor.whatsNew)
                            Divider().padding(.horizontal, 32)
                        }

                        let screenshots = raw.extractedScreenshots
                        if !screenshots.isEmpty {
                            ModDetailScreenshotGallery(urls: screenshots, localization: localization)
                                .id(ModDetailAnchor.screenshots)
                            Divider().padding(.horizontal, 32)
                        }

                        ModDetailDescriptionSection(
                            descriptionText: raw.description,
                            author: authorName,
                            nexusURL: nexusPageURL,
                            supportURL: nexusSupportURL,
                            vm: vm,
                            localization: localization
                        )
                        .id(ModDetailAnchor.description)

                        Divider().padding(.horizontal, 32)

                        ModDetailInfoGrid(
                            provider: authorName,
                            sizeBytes: sizeBytes,
                            category: categoryName,
                            compatibilitySummary: compatTags.first ?? "Stardew Valley",
                            compatibilityDetails: compatTags,
                            languages: languages,
                            adultContent: raw.adultContent ?? hit.adultContent,
                            identifierText: "Nexus #\(hit.modId)",
                            expandLanguages: $expandLanguages,
                            localization: localization
                        )
                        .id(ModDetailAnchor.information)

                        if !byAuthor.isEmpty || !similar.isEmpty {
                            Divider().padding(.horizontal, 32)
                            ModDetailRecommendationsSection(
                                authorName: raw.uploaderName ?? authorName,
                                byAuthor: byAuthor,
                                similar: similar,
                                installedModIds: installedModIds,
                                localization: localization
                            ) { card in
                                vm.navigationStore.setViewingOnlineMod(card.asSearchHit())
                            }
                            .id(ModDetailAnchor.recommendations)
                        }
                    }

                    Spacer(minLength: 32)
                }
            }
            .coordinateSpace(name: "onlineDetailScroll")
        }
        .background(AppDesign.Color.windowBg)
        .toolbar {
            if showStickyToolbar {
                let titleItem = ToolbarItem(placement: .principal) {
                    HStack(spacing: 8) {
                        if let thumbURL {
                            CachedAsyncImage(url: thumbURL)
                                .frame(width: 22, height: 22)
                                .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                        }
                        Text(hit.name)
                            .font(.headline)
                            .lineLimit(1)
                    }
                }
                if #available(macOS 26.0, *) {
                    titleItem.sharedBackgroundVisibility(.hidden)
                } else {
                    titleItem
                }
            }

            if showStickyToolbar {
                ToolbarItem(placement: .primaryAction) {
                    compactPrimaryActionButton
                }
            }

            if let url = nexusPageURL {
                ToolbarItem(placement: .automatic) {
                    ShareLink(item: url)
                        .help(localization.L(L10n.ModStoreDetail.website))
                }
            }
        }
        .task(id: hit.modId) {
            await loadOnlineDetail()
        }
    }

    // MARK: - Primary Actions (Native BorderedProminent Capsule)

    @ViewBuilder
    private var primaryActionButton: some View {
        if vm.downloadingNexusModId == hit.modId {
            HStack(spacing: 8) {
                ProgressView().controlSize(.small)
                if let pct = vm.nexusDownloadProgress?.displayPercent {
                    Text("\(pct)%").font(.subheadline).monospacedDigit()
                }
            }
        } else if vm.hasConfirmedNexusPremium {
            Button {
                vm.downloadModFromNexus(nexusId: hit.modId)
            } label: {
                Text(localization.L(L10n.ModStoreDetail.getMod))
                    .frame(minWidth: 72)
            }
            .buttonStyle(.borderedProminent)
            .buttonBorderShape(.capsule)
            .controlSize(.large)
            .disabled(vm.isDownloadingFromNexus)
        } else if let url = nexusFilesURL ?? nexusPageURL {
            Link(destination: url) {
                Label(localization.L(L10n.ModStoreDetail.openNexus), systemImage: "arrow.up.right.square")
            }
            .buttonStyle(.borderedProminent)
            .buttonBorderShape(.capsule)
            .controlSize(.large)
        }
    }

    @ViewBuilder
    private var compactPrimaryActionButton: some View {
        if vm.hasConfirmedNexusPremium {
            Button {
                vm.downloadModFromNexus(nexusId: hit.modId)
            } label: {
                Text(localization.L(L10n.ModStoreDetail.getMod))
                    .padding(.horizontal, 6)
            }
            .buttonStyle(.borderedProminent)
            .disabled(vm.isDownloadingFromNexus)
        } else if let url = nexusFilesURL ?? nexusPageURL {
            Button {
                NSWorkspace.shared.open(url)
            } label: {
                Text(localization.L(L10n.ModStoreDetail.openNexus))
                    .padding(.horizontal, 6)
            }
            .buttonStyle(.borderedProminent)
        }
    }

    // MARK: - Metric Tap Routing

    private func handleMetricTap(_ target: ModDetailMetricTarget, proxy: ScrollViewProxy) {
        switch target {
        case .nexusPage:
            if let url = nexusPageURL { NSWorkspace.shared.open(url) }
        case .nexusFiles:
            if let url = nexusFilesURL { NSWorkspace.shared.open(url) }
        case .authorRecommendations:
            withAnimation(.easeInOut(duration: 0.25)) {
                proxy.scrollTo(ModDetailAnchor.recommendations, anchor: .top)
            }
        case .languages:
            expandLanguages = true
            withAnimation(.easeInOut(duration: 0.25)) {
                proxy.scrollTo(ModDetailAnchor.information, anchor: .top)
            }
        case .information:
            withAnimation(.easeInOut(duration: 0.25)) {
                proxy.scrollTo(ModDetailAnchor.information, anchor: .top)
            }
        }
    }

    private func primaryLanguageCode(from languages: [String]) -> String {
        guard let first = languages.first else { return "EN" }
        switch first.lowercased() {
        case "chinese": return "ZH"
        case "french": return "FR"
        case "japanese": return "JA"
        case "korean": return "KO"
        case "german": return "DE"
        case "spanish": return "ES"
        case "portuguese": return "PT"
        case "russian": return "RU"
        case "italian": return "IT"
        case "polish": return "PL"
        case "turkish": return "TR"
        case "hungarian": return "HU"
        default: return String(first.prefix(2)).uppercased()
        }
    }

    // MARK: - Loading

    private func loadOnlineDetail() async {
        if let cached = ModDetailCache.load(modId: hit.modId), cached.summary != nil || cached.downloads != nil {
            raw = cached
            isLoading = false
        } else {
            isLoading = true
        }

        if let fresh = await NexusSearchClient.fetchModDetail(modId: hit.modId) {
            raw = fresh
        }
        isLoading = false

        let recs = await NexusSearchClient.fetchRecommendations(
            uploaderId: raw?.uploaderId,
            categoryName: raw?.categoryName ?? hit.categoryName,
            excludingModId: hit.modId
        )
        byAuthor = recs.byAuthor
        similar = recs.similar
    }
}
