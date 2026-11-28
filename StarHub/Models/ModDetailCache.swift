import Foundation

struct NexusRequirementItem: Codable, Equatable, Identifiable, Sendable {
    var id: String { "\(modId ?? 0):\(modName)" }
    let modId: Int?
    let modName: String
    let url: String?
    let externalRequirement: Bool
}

struct ModDetailRaw: Codable, Sendable {
    let description: String
    let changelog: String
    /// Nexus endorsement count (`nil` in older cache files).
    var endorsements: Int? = nil
    var pictureURL: String? = nil
    var releaseDates: [String: Date]? = nil

    // Extended App Store–style metadata (optional for backward-compatible cache decoding).
    var summary: String? = nil
    var downloads: Int? = nil
    var adultContent: Bool? = nil
    var fileSizeKB: Int? = nil
    var author: String? = nil
    var uploaderName: String? = nil
    var uploaderId: Int? = nil
    var categoryName: String? = nil
    var createdAt: Date? = nil
    var updatedAt: Date? = nil
    var tags: [String]? = nil
    var latestVersion: String? = nil
    var requirements: [NexusRequirementItem]? = nil

    struct ChangelogEntry: Identifiable, Equatable, Sendable {
        var id: String { version }
        let version: String
        let date: Date?
        let notes: String
    }

    func notes(for version: String) -> String? {
        var matchesVersion = false
        var notes: [String] = []
        for line in changelog.components(separatedBy: "\n") {
            if line.hasPrefix("**"), line.hasSuffix("**"), line.count > 4 {
                if matchesVersion { break }
                let heading = String(line.dropFirst(2).dropLast(2))
                matchesVersion = NexusUpdateChecker.compare(heading, version) == .orderedSame
            } else if matchesVersion {
                notes.append(line)
            }
        }
        let text = notes.joined(separator: "\n").trimmingCharacters(in: .whitespacesAndNewlines)
        return text.isEmpty ? nil : text
    }

    func releaseDate(for version: String) -> Date? {
        releaseDates?.filter { NexusUpdateChecker.compare($0.key, version) == .orderedSame }
            .values.max()
    }

    /// Parses the Markdown changelog (`**version**\nlines`) into structured entries.
    var parsedChangelogEntries: [ChangelogEntry] {
        var entries: [ChangelogEntry] = []
        var currentVersion: String?
        var currentLines: [String] = []

        func flush() {
            guard let version = currentVersion else { return }
            let body = currentLines.joined(separator: "\n").trimmingCharacters(in: .whitespacesAndNewlines)
            if !body.isEmpty {
                entries.append(ChangelogEntry(version: version, date: releaseDate(for: version), notes: body))
            }
        }

        for line in changelog.components(separatedBy: "\n") {
            if line.hasPrefix("**"), line.hasSuffix("**"), line.count > 4 {
                flush()
                currentVersion = String(line.dropFirst(2).dropLast(2)).trimmingCharacters(in: .whitespaces)
                currentLines = []
            } else if currentVersion != nil {
                currentLines.append(line)
            }
        }
        flush()
        return entries
    }

    /// Deduplicated screenshot URLs from `pictureURL` + `[img]...[/img]` in BBCode description,
    /// filtering out donation/status badges.
    var extractedScreenshots: [URL] {
        var seen = Set<String>()
        var urls: [URL] = []

        func appendIfValid(_ raw: String) {
            let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty, let url = URL(string: trimmed),
                  let scheme = url.scheme?.lowercased(), scheme == "http" || scheme == "https" else { return }
            let lower = trimmed.lowercased()
            let blockedSubstrings = [
                "shields.io", "ko-fi", "kofi", "patreon", "paypal", "buymeacoffee",
                "discord.com", "discordapp", "badge", "button", "donate", "sponsor",
                "nexusmods.com/assets", "staticdelivery.nexusmods.com/Images/shared"
            ]
            if blockedSubstrings.contains(where: { lower.contains($0) }) { return }
            if seen.insert(trimmed).inserted {
                urls.append(url)
            }
        }

        if let pic = pictureURL {
            appendIfValid(pic)
        }

        if let regex = try? NSRegularExpression(pattern: "\\[img\\](.*?)\\[/img\\]", options: [.caseInsensitive, .dotMatchesLineSeparators]) {
            let ns = description as NSString
            let matches = regex.matches(in: description, range: NSRange(location: 0, length: ns.length))
            for match in matches where match.numberOfRanges > 1 {
                appendIfValid(ns.substring(with: match.range(at: 1)))
            }
        }

        return urls
    }

    private static let knownLanguages: Set<String> = [
        "English", "Chinese", "French", "German", "Spanish", "Japanese", "Korean",
        "Portuguese", "Russian", "Italian", "Polish", "Turkish", "Hungarian",
        "Thai", "Vietnamese", "Ukrainian", "Dutch", "Czech", "Swedish"
    ]

    /// Language names declared via Nexus tags.
    var extractedLanguages: [String] {
        (tags ?? []).filter { Self.knownLanguages.contains($0) }
    }

    /// Game version / framework compatibility tags declared on Nexus.
    var extractedCompatibilityTags: [String] {
        (tags ?? []).filter { tag in
            let lower = tag.lowercased()
            return lower.contains("compatible") || lower.hasPrefix("version ") || lower == "smapi" || lower == "content patcher"
        }
    }
}

/// File-backed cache (Caches/) for raw mod description + changelog, keyed by
/// modId. Not UserDefaults — these blobs are large.
enum ModDetailCache {
    private static var dir: URL {
        let base = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
        let d = base.appendingPathComponent("ModDetails", isDirectory: true)
        try? FileManager.default.createDirectory(at: d, withIntermediateDirectories: true)
        return d
    }
    private static func file(_ modId: Int) -> URL { dir.appendingPathComponent("\(modId).json") }

    static func load(modId: Int) -> ModDetailRaw? {
        guard let data = try? Data(contentsOf: file(modId)) else { return nil }
        return try? JSONDecoder().decode(ModDetailRaw.self, from: data)
    }
    static func save(modId: Int, _ raw: ModDetailRaw) {
        if let data = try? JSONEncoder().encode(raw) { try? data.write(to: file(modId), options: .atomic) }
    }
}
