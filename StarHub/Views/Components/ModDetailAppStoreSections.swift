import SwiftUI

// MARK: - Scroll Anchors & Metric Jump Actions

enum ModDetailAnchor: String, Hashable {
    case top
    case whatsNew
    case screenshots
    case description
    case information
    case recommendations
}

enum ModDetailMetricTarget {
    case nexusPage
    case nexusFiles
    case authorRecommendations
    case languages
    case information
}

// MARK: - 1. Hero Section (Cover Backdrop + App Store Header)

struct ModDetailHeroSection<PrimaryAction: View, TitleAccessory: View>: View {
    let title: String
    let subtitle: String?
    let coverURL: URL?
    let thumbnailURL: URL?
    @ViewBuilder let titleAccessory: () -> TitleAccessory
    @ViewBuilder let primaryAction: () -> PrimaryAction

    init(title: String,
         subtitle: String?,
         coverURL: URL?,
         thumbnailURL: URL?,
         @ViewBuilder titleAccessory: @escaping () -> TitleAccessory = { EmptyView() },
         @ViewBuilder primaryAction: @escaping () -> PrimaryAction) {
        self.title = title
        self.subtitle = subtitle
        self.coverURL = coverURL
        self.thumbnailURL = thumbnailURL
        self.titleAccessory = titleAccessory
        self.primaryAction = primaryAction
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if let coverURL {
                CachedAsyncImage(url: coverURL, contentMode: .fit)
                    .frame(maxWidth: .infinity, maxHeight: 540)
                    .mask(
                        LinearGradient(
                            stops: [
                                .init(color: .black, location: 0.0),
                                .init(color: .black, location: 0.80),
                                .init(color: .clear, location: 1.0)
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .allowsHitTesting(false)
            }

            VStack(alignment: .leading, spacing: 8) {
                HStack(alignment: .center, spacing: 16) {
                    Text(title)
                        .font(.largeTitle.bold())
                        .lineLimit(2)
                    Spacer(minLength: 0)
                    titleAccessory()
                }

                if let subtitle, !subtitle.isEmpty {
                    Text(subtitle)
                        .font(.title3)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }

                primaryAction()
            }
            .padding(.horizontal, 32)
            .padding(.top, coverURL == nil ? 24 : 4)
            .padding(.bottom, 20)
        }
    }
}

// MARK: - 2. Interactive 6-Column Metric Strip

struct ModDetailMetricStrip: View {
    let endorsements: Int?
    let adultContent: Bool
    let downloads: Int?
    let author: String
    let primaryLanguageCode: String
    let extraLanguageCount: Int
    let sizeBytes: Int64?
    @ObservedObject var localization: LocalizationStore
    let onTap: (ModDetailMetricTarget) -> Void

    var body: some View {
        VStack(spacing: 0) {
            Divider()
            HStack(spacing: 0) {
                metricCell(
                    header: localization.L(L10n.ModStoreDetail.metricEndorsements),
                    value: endorsements.map { $0.formatted(.number.notation(.compactName)) } ?? "—",
                    footer: "Nexus",
                    icon: nil,
                    target: .nexusPage
                )
                verticalDivider
                metricCell(
                    header: localization.L(L10n.ModStoreDetail.metricAge),
                    value: localization.L(adultContent ? L10n.ModStoreDetail.ageAdult : L10n.ModStoreDetail.ageAll),
                    footer: adultContent ? "NSFW" : "SFW",
                    icon: nil,
                    target: .information
                )
                verticalDivider
                metricCell(
                    header: localization.L(L10n.ModStoreDetail.metricDownloads),
                    value: downloads.map { $0.formatted(.number.notation(.compactName)) } ?? "—",
                    footer: "Nexus",
                    icon: nil,
                    target: .nexusFiles
                )
                verticalDivider
                metricCell(
                    header: localization.L(L10n.ModStoreDetail.metricAuthor),
                    value: nil,
                    footer: author.isEmpty ? "—" : author,
                    icon: "person.crop.square",
                    target: .authorRecommendations
                )
                verticalDivider
                metricCell(
                    header: localization.L(L10n.ModStoreDetail.metricLanguages),
                    value: primaryLanguageCode,
                    footer: extraLanguageCount > 0
                        ? String(format: localization.L(L10n.ModStoreDetail.langMoreCount), Int64(extraLanguageCount))
                        : "i18n",
                    icon: nil,
                    target: .languages
                )
                verticalDivider
                metricCell(
                    header: localization.L(L10n.ModStoreDetail.metricSize),
                    value: formattedSizeValue,
                    footer: formattedSizeUnit,
                    icon: nil,
                    target: .information
                )
            }
            .padding(.vertical, 12)
            Divider()
        }
        .padding(.horizontal, 32)
    }

    private var formattedSizeValue: String {
        guard let bytes = sizeBytes, bytes > 0 else { return "—" }
        let parts = bytes.formatted(.byteCount(style: .file)).split(separator: " ")
        return parts.first.map(String.init) ?? "—"
    }

    private var formattedSizeUnit: String {
        guard let bytes = sizeBytes, bytes > 0 else { return "—" }
        let parts = bytes.formatted(.byteCount(style: .file)).split(separator: " ")
        return parts.count > 1 ? String(parts[1]) : ""
    }

    private var verticalDivider: some View {
        Divider()
            .frame(height: 36)
    }

    private func metricCell(header: String, value: String?, footer: String,
                            icon: String?, target: ModDetailMetricTarget) -> some View {
        Button {
            onTap(target)
        } label: {
            VStack(spacing: 5) {
                Text(header)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)

                if let icon {
                    Image(systemName: icon)
                        .font(.system(size: 22, weight: .medium))
                        .foregroundStyle(.secondary)
                        .frame(height: 28)
                } else {
                    Text(value ?? "—")
                        .font(.system(size: 22, weight: .bold, design: .rounded))
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                        .frame(height: 28)
                }

                Text(footer)
                    .font(.footnote)
                    .foregroundStyle(.tertiary)
                    .lineLimit(1)
                    .truncationMode(.tail)
            }
            .frame(maxWidth: .infinity)
            .padding(.horizontal, 6)
            .padding(.vertical, 4)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .pointingHandCursor()
    }
}

// MARK: - 3. What's New & Version History

struct ModDetailWhatsNewSection: View {
    let entries: [ModDetailRaw.ChangelogEntry]
    let fallbackVersion: String
    let fallbackDate: Date?
    @ObservedObject var localization: LocalizationStore

    @State private var expanded = false
    @State private var showHistorySheet = false

    private var latest: ModDetailRaw.ChangelogEntry? { entries.first }

    var body: some View {
        if let latest {
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .firstTextBaseline) {
                    Text(localization.L(L10n.ModStoreDetail.whatsNew))
                        .font(.title2.bold())
                    Spacer()
                    if entries.count > 1 {
                        Button(localization.L(L10n.ModStoreDetail.versionHistory)) {
                            showHistorySheet = true
                        }
                        .buttonStyle(.link)
                        .font(.body)
                    }
                }

                HStack(alignment: .top, spacing: 24) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(latest.notes)
                            .font(.body)
                            .lineSpacing(3)
                            .foregroundStyle(.primary.opacity(0.92))
                            .lineLimit(expanded ? nil : 4)
                            .fixedSize(horizontal: false, vertical: true)

                        if latest.notes.count > 160 || latest.notes.components(separatedBy: "\n").count > 4 {
                            Button(localization.L(expanded ? L10n.ModStoreDetail.less : L10n.ModStoreDetail.more)) {
                                withAnimation(.easeInOut(duration: 0.18)) { expanded.toggle() }
                            }
                            .buttonStyle(.link)
                            .font(.body)
                        }
                    }

                    Spacer(minLength: 16)

                    VStack(alignment: .trailing, spacing: 4) {
                        if let date = latest.date ?? fallbackDate {
                            Text(date.formatted(.relative(presentation: .named)))
                                .font(.callout)
                                .foregroundStyle(.secondary)
                        }
                        Text(String(format: localization.L(L10n.Mods.versionPrefix),
                                    latest.version.isEmpty ? fallbackVersion : latest.version))
                            .font(.callout)
                            .foregroundStyle(.secondary)
                            .monospacedDigit()
                    }
                    .fixedSize()
                }
            }
            .padding(.horizontal, 32)
            .sheet(isPresented: $showHistorySheet) {
                ModVersionHistorySheet(entries: entries, localization: localization)
            }
        }
    }
}

private struct ModVersionHistorySheet: View {
    let entries: [ModDetailRaw.ChangelogEntry]
    @ObservedObject var localization: LocalizationStore
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text(localization.L(L10n.ModStoreDetail.versionHistory))
                    .font(.title3.bold())
                Spacer()
                Button(localization.L(L10n.Main.close)) { dismiss() }
                    .keyboardShortcut(.cancelAction)
            }
            .padding(16)

            Divider()

            List(entries) { entry in
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text(String(format: localization.L(L10n.Mods.versionPrefix), entry.version))
                            .font(.headline)
                            .monospacedDigit()
                        Spacer()
                        if let date = entry.date {
                            Text(date.formatted(date: .abbreviated, time: .omitted))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    Text(entry.notes)
                        .font(.body)
                        .foregroundStyle(.secondary)
                        .textSelection(.enabled)
                }
                .padding(.vertical, 6)
            }
        }
        .frame(minWidth: 520, idealWidth: 580, minHeight: 420, idealHeight: 520)
    }
}

// MARK: - 4. Screenshot Preview Gallery

struct ModDetailScreenshotGallery: View {
    let urls: [URL]
    @ObservedObject var localization: LocalizationStore

    @State private var inspectingURL: URL?

    var body: some View {
        if !urls.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                Text(localization.L(L10n.ModStoreDetail.preview))
                    .font(.title2.bold())
                    .padding(.horizontal, 32)

                ScrollView(.horizontal, showsIndicators: false) {
                    LazyHStack(spacing: 16) {
                        ForEach(urls, id: \.absoluteString) { url in
                            Button {
                                inspectingURL = url
                            } label: {
                                let shape = RoundedRectangle(cornerRadius: 12, style: .continuous)
                                CachedAsyncImage(url: url)
                                    .frame(width: 360, height: 220)
                                    .clipShape(shape)
                                    .overlay(shape.strokeBorder(Color.primary.opacity(0.12), lineWidth: 1))
                            }
                            .buttonStyle(.plain)
                            .pointingHandCursor()
                        }
                    }
                    .scrollTargetLayout()
                    .padding(.horizontal, 32)
                }
                .scrollTargetBehavior(.viewAligned)
            }
            .sheet(item: Binding(
                get: { inspectingURL.map { IdentifiableURL(url: $0) } },
                set: { inspectingURL = $0?.url }
            )) { item in
                ScreenshotLightboxSheet(url: item.url, localization: localization)
            }
        }
    }
}

private struct IdentifiableURL: Identifiable {
    var id: String { url.absoluteString }
    let url: URL
}

private struct ScreenshotLightboxSheet: View {
    let url: URL
    @ObservedObject var localization: LocalizationStore
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Link(destination: url) {
                    Label(localization.L(L10n.ModStoreDetail.website), systemImage: "safari")
                }
                .font(.subheadline)
                Spacer()
                Button(localization.L(L10n.Main.close)) { dismiss() }
                    .keyboardShortcut(.cancelAction)
            }
            .padding(14)

            Divider()

            CachedAsyncImage(url: url)
                .scaledToFit()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .padding(16)
        }
        .frame(minWidth: 720, idealWidth: 880, minHeight: 480, idealHeight: 600)
    }
}

// MARK: - 5. Description + Website & Support Links

struct ModDetailDescriptionSection: View {
    let descriptionText: String
    let author: String
    let nexusURL: URL?
    let supportURL: URL?
    var vm: StarHubViewModel
    @ObservedObject var localization: LocalizationStore

    @State private var expanded = false

    var body: some View {
        HStack(alignment: .top, spacing: 28) {
            VStack(alignment: .leading, spacing: 8) {
                if descriptionText.isEmpty {
                    Text("—")
                        .foregroundStyle(.secondary)
                } else if expanded {
                    DescriptionBlocksView(
                        blocks: DescriptionBlockParser.parse(descriptionText),
                        vm: vm,
                        localization: localization
                    )
                    Button(localization.L(L10n.ModStoreDetail.less)) {
                        withAnimation(.easeInOut(duration: 0.2)) { expanded = false }
                    }
                    .buttonStyle(.link)
                    .font(.body)
                } else {
                    Text(plainPreviewText)
                        .font(.body)
                        .lineSpacing(3)
                        .foregroundStyle(.primary.opacity(0.92))
                        .lineLimit(5)
                        .fixedSize(horizontal: false, vertical: true)

                    Button(localization.L(L10n.ModStoreDetail.more)) {
                        withAnimation(.easeInOut(duration: 0.2)) { expanded = true }
                    }
                    .buttonStyle(.link)
                    .font(.body)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            // Trailing App Store–style links column (Author / Website / Support)
            VStack(alignment: .trailing, spacing: 10) {
                if !author.isEmpty {
                    Text(author)
                        .font(.body.weight(.medium))
                        .foregroundStyle(.tint)
                }
                if let nexusURL {
                    Link(destination: nexusURL) {
                        HStack(spacing: 6) {
                            Text(localization.L(L10n.ModStoreDetail.website))
                            Image(systemName: "safari")
                        }
                        .font(.body)
                    }
                }
                if let supportURL {
                    Link(destination: supportURL) {
                        HStack(spacing: 6) {
                            Text(localization.L(L10n.ModStoreDetail.support))
                            Image(systemName: "questionmark.circle")
                        }
                        .font(.body)
                    }
                }
            }
            .fixedSize()
        }
        .padding(.horizontal, 32)
    }

    private var plainPreviewText: String {
        descriptionText
            .replacingOccurrences(of: "\\[/?[^\\]]+\\]", with: "", options: .regularExpression)
            .replacingOccurrences(of: "<br\\s*/?>", with: "\n", options: [.regularExpression, .caseInsensitive])
            .replacingOccurrences(of: "<[^>]+>", with: "", options: .regularExpression)
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }
}

// MARK: - 6. Information 3-Column Grid (Native DisclosureGroup)

struct ModDetailInfoGrid: View {
    let provider: String
    let sizeBytes: Int64?
    let category: String
    let compatibilitySummary: String
    let compatibilityDetails: [String]
    let languages: [String]
    let adultContent: Bool
    let identifierText: String
    @Binding var expandLanguages: Bool
    @ObservedObject var localization: LocalizationStore

    @State private var expandCompatibility = false

    private let columns = [
        GridItem(.flexible(), spacing: 28, alignment: .topLeading),
        GridItem(.flexible(), spacing: 28, alignment: .topLeading),
        GridItem(.flexible(), spacing: 28, alignment: .topLeading)
    ]

    private var localizedLanguages: [String] {
        let locale = Locale(identifier: localization.currentLanguage)
        return languages.map { raw in
            Self.localizedLanguageName(raw, locale: locale)
        }
    }

    private var languageJoinSeparator: String {
        localization.currentLanguage.hasPrefix("zh") ? "、" : ", "
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text(localization.L(L10n.ModStoreDetail.information))
                .font(.title2.bold())

            LazyVGrid(columns: columns, alignment: .leading, spacing: 22) {
                infoCell(title: localization.L(L10n.ModStoreDetail.infoProvider),
                         value: provider.isEmpty ? "—" : provider)

                infoCell(title: localization.L(L10n.ModStoreDetail.infoSize),
                         value: sizeBytes.map { $0.formatted(.byteCount(style: .file)) } ?? "—")

                infoCell(title: localization.L(L10n.ModStoreDetail.infoCategory),
                         value: category.isEmpty ? "—" : category)

                // App Store–style expandable Compatibility cell (trailing chevron, bold-title/detail blocks when expanded)
                VStack(alignment: .leading, spacing: 6) {
                    Text(localization.L(L10n.ModStoreDetail.infoCompatibility))
                        .font(.footnote)
                        .foregroundStyle(.secondary)

                    if compatibilityDetails.isEmpty {
                        Text(compatibilitySummary)
                            .font(.body)
                    } else if expandCompatibility {
                        VStack(alignment: .leading, spacing: 12) {
                            ForEach(structuredCompatibilityItems, id: \.title) { item in
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(item.title)
                                        .font(.body.weight(.semibold))
                                    Text(item.detail)
                                        .font(.body)
                                        .foregroundStyle(.primary.opacity(0.9))
                                }
                            }
                        }
                        .contentShape(.rect)
                        .onTapGesture {
                            withAnimation(.easeInOut(duration: 0.18)) { expandCompatibility = false }
                        }
                    } else {
                        Button {
                            withAnimation(.easeInOut(duration: 0.18)) { expandCompatibility = true }
                        } label: {
                            HStack(alignment: .center, spacing: 6) {
                                Text(compatibilitySummary)
                                    .font(.body)
                                    .lineLimit(1)
                                Spacer(minLength: 4)
                                Image(systemName: "chevron.down")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(.secondary)
                            }
                            .contentShape(.rect)
                        }
                        .buttonStyle(.plain)
                        .pointingHandCursor()
                    }
                }

                // App Store–style expandable Languages cell (localized names separated by "、" / ", ")
                VStack(alignment: .leading, spacing: 6) {
                    Text(localization.L(L10n.ModStoreDetail.infoLanguages))
                        .font(.footnote)
                        .foregroundStyle(.secondary)

                    let displayLangs = localizedLanguages
                    if displayLangs.count <= 1 {
                        Text(displayLangs.first ?? "—")
                            .font(.body)
                    } else if expandLanguages {
                        Text(displayLangs.joined(separator: languageJoinSeparator))
                            .font(.body)
                            .lineSpacing(3)
                            .fixedSize(horizontal: false, vertical: true)
                            .contentShape(.rect)
                            .onTapGesture {
                                withAnimation(.easeInOut(duration: 0.18)) { expandLanguages = false }
                            }
                    } else {
                        let summary = "\(displayLangs[0]) " + String(
                            format: localization.L(L10n.ModStoreDetail.langMoreCount),
                            Int64(displayLangs.count - 1)
                        )
                        Button {
                            withAnimation(.easeInOut(duration: 0.18)) { expandLanguages = true }
                        } label: {
                            HStack(alignment: .center, spacing: 6) {
                                Text(summary)
                                    .font(.body)
                                    .lineLimit(1)
                                Spacer(minLength: 4)
                                Image(systemName: "chevron.down")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(.secondary)
                            }
                            .contentShape(.rect)
                        }
                        .buttonStyle(.plain)
                        .pointingHandCursor()
                    }
                }

                infoCell(title: localization.L(L10n.ModStoreDetail.infoAgeRating),
                         value: localization.L(adultContent ? L10n.ModStoreDetail.ageAdult : L10n.ModStoreDetail.ageAll))

                if !identifierText.isEmpty {
                    infoCell(title: localization.L(L10n.ModStoreDetail.infoIdentifier),
                             value: identifierText)
                }
            }
        }
        .padding(.horizontal, 32)
    }

    private struct CompatibilityItem {
        let title: String
        let detail: String
    }

    private var structuredCompatibilityItems: [CompatibilityItem] {
        let versions = compatibilityDetails.filter { $0.lowercased().contains("version ") || $0.lowercased().contains("compatible") }
        let frameworks = compatibilityDetails.filter { !versions.contains($0) }
        var items: [CompatibilityItem] = []
        if !versions.isEmpty {
            items.append(CompatibilityItem(title: "Stardew Valley", detail: versions.joined(separator: languageJoinSeparator)))
        }
        for fw in frameworks {
            items.append(CompatibilityItem(title: fw, detail: compatibilitySummary))
        }
        if items.isEmpty {
            items.append(CompatibilityItem(title: "Stardew Valley", detail: compatibilitySummary))
        }
        return items
    }

    private static func localizedLanguageName(_ raw: String, locale: Locale) -> String {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        let nameToCode: [String: String] = [
            "english": "en", "chinese": "zh-Hans", "french": "fr", "german": "de",
            "spanish": "es", "japanese": "ja", "korean": "ko", "portuguese": "pt",
            "russian": "ru", "italian": "it", "polish": "pl", "turkish": "tr",
            "hungarian": "hu", "thai": "th", "vietnamese": "vi", "ukrainian": "uk",
            "dutch": "nl", "czech": "cs", "swedish": "sv",
            "zh": "zh-Hans", "zh-cn": "zh-Hans", "zh-tw": "zh-Hant"
        ]
        let code = nameToCode[trimmed.lowercased()] ?? trimmed
        return locale.localizedString(forIdentifier: code)
            ?? locale.localizedString(forLanguageCode: code)
            ?? trimmed
    }

    private func infoCell(title: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.footnote)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.body)
                .textSelection(.enabled)
        }
    }
}

// MARK: - 7. Recommendations ("More by Author" + "You Might Also Like")

struct ModDetailRecommendationsSection: View {
    let authorName: String
    let byAuthor: [NexusModCardSummary]
    let similar: [NexusModCardSummary]
    let installedModIds: Set<Int>
    @ObservedObject var localization: LocalizationStore
    let onSelect: (NexusModCardSummary) -> Void

    private let columns = [
        GridItem(.flexible(), spacing: 18),
        GridItem(.flexible(), spacing: 18),
        GridItem(.flexible(), spacing: 18)
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            if !byAuthor.isEmpty, !authorName.isEmpty {
                VStack(alignment: .leading, spacing: 14) {
                    Text(String(format: localization.L(L10n.ModStoreDetail.moreByAuthor), authorName))
                        .font(.title2.bold())
                    LazyVGrid(columns: columns, alignment: .leading, spacing: 16) {
                        ForEach(byAuthor) { card in
                            RecommendationRowCard(
                                card: card,
                                isInstalled: installedModIds.contains(card.modId),
                                localization: localization,
                                onTap: { onSelect(card) }
                            )
                        }
                    }
                }
            }

            if !similar.isEmpty {
                if !byAuthor.isEmpty { Divider() }
                VStack(alignment: .leading, spacing: 14) {
                    Text(localization.L(L10n.ModStoreDetail.youMightLike))
                        .font(.title2.bold())
                    LazyVGrid(columns: columns, alignment: .leading, spacing: 16) {
                        ForEach(similar) { card in
                            RecommendationRowCard(
                                card: card,
                                isInstalled: installedModIds.contains(card.modId),
                                localization: localization,
                                onTap: { onSelect(card) }
                            )
                        }
                    }
                }
            }
        }
        .padding(.horizontal, 32)
    }
}

private struct RecommendationRowCard: View {
    let card: NexusModCardSummary
    let isInstalled: Bool
    @ObservedObject var localization: LocalizationStore
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 12) {
                let shape = RoundedRectangle(cornerRadius: 12, style: .continuous)
                ZStack {
                    shape.fill(.quaternary)
                    if let url = card.thumbnailURL ?? card.pictureURL {
                        CachedAsyncImage(url: url)
                    } else {
                        Image(systemName: "puzzlepiece.extension")
                            .foregroundStyle(.secondary)
                    }
                }
                .frame(width: 54, height: 54)
                .clipShape(shape)
                .overlay(shape.strokeBorder(Color.primary.opacity(0.10), lineWidth: 0.5))

                VStack(alignment: .leading, spacing: 3) {
                    Text(card.name)
                        .font(.headline)
                        .lineLimit(1)
                    if let summary = card.summary {
                        Text(summary)
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                    Text(isInstalled
                         ? localization.L(L10n.Discovery.alreadyInstalled)
                         : localization.L(L10n.ModStoreDetail.getMod))
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(isInstalled ? Color.secondary : Color.accentColor)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 2)
                        .background(Capsule().fill(Color.primary.opacity(0.06)))
                        .padding(.top, 2)
                }

                Spacer(minLength: 0)
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .pointingHandCursor()
    }
}
