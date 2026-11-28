import Foundation

/// Compact mod summary card returned by Nexus GraphQL v2 recommendation queries.
struct NexusModCardSummary: Identifiable, Equatable, Sendable {
    var id: Int { modId }
    let modId: Int
    let name: String
    let summary: String?
    let version: String
    let endorsements: Int?
    let thumbnailURL: URL?
    let pictureURL: URL?
    let author: String?
    let categoryName: String?

    /// Converts to a `NexusModSearch.Hit` so tapping a recommendation can push
    /// straight into the unified detail view.
    func asSearchHit() -> NexusModSearch.Hit {
        NexusModSearch.Hit(
            modId: modId,
            name: name,
            version: version,
            updatedAt: nil,
            categoryName: categoryName ?? "",
            uploader: author ?? "",
            adultContent: false,
            tags: [],
            endorsements: endorsements,
            summary: summary,
            thumbnailUrl: thumbnailURL?.absoluteString ?? pictureURL?.absoluteString,
            categoryId: nil
        )
    }
}

/// Keyless Nexus Mods GraphQL v2 detail & recommendation queries.
enum NexusModDetailV2 {
    static let endpoint = URL(string: "https://api.nexusmods.com/v2/graphql")!
    static let stardewGameId = 1303

    /// Single keyless GraphQL request fetching full App Store–style mod metadata
    /// plus `modFiles` changelogs & release dates.
    static func body(modId: Int, gameId: Int) -> Data? {
        let query = """
        query ModDetailRaw($game: String!, $id: String!, $modId: ID!, $gameId: ID!) {
          mods(filter: { gameId: { value: $game, op: EQUALS },
                         modId: { value: $id, op: EQUALS } }, count: 1) {
            nodes {
              name summary description version
              endorsements downloads adultContent fileSize
              createdAt updatedAt
              author
              uploader { name memberId }
              modCategory { name }
              tags { name }
              thumbnailUrl pictureUrl
              modRequirements {
                nexusRequirements { nodes { modId modName url externalRequirement } }
              }
            }
          }
          modFiles(modId: $modId, gameId: $gameId) { version date sizeInBytes changelogText }
        }
        """
        let variables: [String: Any] = [
            "game": String(gameId),
            "id": String(modId),
            "modId": String(modId),
            "gameId": String(gameId)
        ]
        return try? JSONSerialization.data(withJSONObject: ["query": query, "variables": variables])
    }

    static func decode(_ data: Data) -> Result<ModDetailRaw, NexusModSearch.Failure> {
        let parsed: Any
        do { parsed = try JSONSerialization.jsonObject(with: data) } catch { return .failure(.malformed) }
        guard let root = parsed as? [String: Any] else { return .failure(.malformed) }
        if let errors = root["errors"] as? [[String: Any]], !errors.isEmpty {
            let message = errors.compactMap { $0["message"] as? String }.joined(separator: " · ")
            return .failure(.service(message.isEmpty ? "unknown" : message))
        }
        let payload = root["data"] as? [String: Any]
        let nodes = (payload?["mods"] as? [String: Any])?["nodes"] as? [[String: Any]]
        guard let mod = nodes?.first else { return .failure(.malformed) }
        let description = (mod["description"] as? String) ?? ""
        let summary = (mod["summary"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !description.isEmpty || !(summary ?? "").isEmpty else { return .failure(.malformed) }

        let files = (payload?["modFiles"] as? [[String: Any]]) ?? []
        let changelog = NexusUpdateChecker.formatChangelogs(mergeChangelogs(files))
        let picture = [mod["pictureUrl"], mod["thumbnailUrl"]]
            .compactMap { $0 as? String }.first { !$0.isEmpty }

        var dates: [String: Date] = [:]
        var maxFileBytes: Int64 = 0
        for file in files {
            if let bytes = int64Value(file["sizeInBytes"]), bytes > maxFileBytes {
                maxFileBytes = bytes
            }
            guard let version = file["version"] as? String, let epoch = file["date"] as? Int, epoch > 0
            else { continue }
            let date = Date(timeIntervalSince1970: TimeInterval(epoch))
            dates[version] = max(date, dates[version] ?? date)
        }

        let rawFileSizeKB = (mod["fileSize"] as? Int) ?? (maxFileBytes > 0 ? Int(maxFileBytes / 1024) : nil)
        let uploader = mod["uploader"] as? [String: Any]
        let uploaderName = uploader?["name"] as? String
        let uploaderId = intValue(uploader?["memberId"])
        let categoryName = (mod["modCategory"] as? [String: Any])?["name"] as? String
        let tags = ((mod["tags"] as? [[String: Any]]) ?? []).compactMap { $0["name"] as? String }

        let reqNodes = ((mod["modRequirements"] as? [String: Any])?["nexusRequirements"] as? [String: Any])?["nodes"] as? [[String: Any]] ?? []
        let requirements: [NexusRequirementItem] = reqNodes.compactMap { node in
            guard let name = node["modName"] as? String, !name.isEmpty else { return nil }
            return NexusRequirementItem(
                modId: intValue(node["modId"]),
                modName: name,
                url: (node["url"] as? String).flatMap { $0.isEmpty ? nil : $0 },
                externalRequirement: (node["externalRequirement"] as? Bool) ?? false
            )
        }

        var raw = ModDetailRaw(
            description: description,
            changelog: changelog,
            endorsements: mod["endorsements"] as? Int,
            pictureURL: picture,
            releaseDates: dates
        )
        raw.summary = (summary?.isEmpty == true) ? nil : summary
        raw.downloads = mod["downloads"] as? Int
        raw.adultContent = mod["adultContent"] as? Bool
        raw.fileSizeKB = rawFileSizeKB
        raw.author = (mod["author"] as? String).flatMap { $0.isEmpty ? nil : $0 }
        raw.uploaderName = uploaderName
        raw.uploaderId = uploaderId
        raw.categoryName = categoryName
        raw.createdAt = parseISO8601(mod["createdAt"] as? String)
        raw.updatedAt = parseISO8601(mod["updatedAt"] as? String)
        raw.tags = tags.isEmpty ? nil : tags
        raw.latestVersion = mod["version"] as? String
        raw.requirements = requirements.isEmpty ? nil : requirements

        return .success(raw)
    }

    /// Keyless GraphQL fetch for mod detail, automatically saving to `ModDetailCache`.
    static func fetchDetail(modId: Int, gameId: Int = stardewGameId) async -> ModDetailRaw? {
        guard let bodyData = body(modId: modId, gameId: gameId) else { return nil }
        var request = URLRequest(url: endpoint)
        request.httpMethod = "POST"
        request.httpBody = bodyData
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("StarHub", forHTTPHeaderField: "User-Agent")
        request.timeoutInterval = 15

        guard let (data, response) = try? await URLSession.shared.data(for: request),
              let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode),
              case .success(let raw) = decode(data)
        else { return nil }

        ModDetailCache.save(modId: modId, raw)
        return raw
    }

    // MARK: - Recommendations (More by Author + Similar in Category)

    static func recommendationsBody(uploaderId: Int?, categoryName: String?, gameId: Int = stardewGameId) -> Data? {
        var fields: [String] = []
        var variables: [String: Any] = ["game": String(gameId)]
        var varDecls: [String] = ["$game: String!"]

        if let uploaderId, uploaderId > 0 {
            varDecls.append("$uploaderId: String!")
            variables["uploaderId"] = String(uploaderId)
            fields.append("""
              byAuthor: mods(filter: { gameId: { value: $game, op: EQUALS },
                                       uploaderId: { value: $uploaderId, op: EQUALS } },
                             count: 7, sort: { endorsements: { direction: DESC } }) {
                nodes { modId name summary version endorsements thumbnailUrl pictureUrl author modCategory { name } }
              }
            """)
        }

        if let categoryName, !categoryName.isEmpty {
            varDecls.append("$cat: String!")
            variables["cat"] = categoryName
            fields.append("""
              similar: mods(filter: { gameId: { value: $game, op: EQUALS },
                                      categoryName: { value: $cat, op: EQUALS } },
                            count: 7, sort: { endorsements: { direction: DESC } }) {
                nodes { modId name summary version endorsements thumbnailUrl pictureUrl author modCategory { name } }
              }
            """)
        }

        guard !fields.isEmpty else { return nil }
        let query = "query ModRecommendations(\(varDecls.joined(separator: ", "))) {\n\(fields.joined(separator: "\n"))\n}"
        return try? JSONSerialization.data(withJSONObject: ["query": query, "variables": variables])
    }

    static func decodeRecommendations(_ data: Data, excludingModId: Int) -> (byAuthor: [NexusModCardSummary], similar: [NexusModCardSummary]) {
        guard let root = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any],
              let payload = root["data"] as? [String: Any] else { return ([], []) }

        func parseNodes(_ key: String) -> [NexusModCardSummary] {
            let nodes = ((payload[key] as? [String: Any])?["nodes"] as? [[String: Any]]) ?? []
            return nodes.compactMap { node in
                guard let id = intValue(node["modId"]), id != excludingModId,
                      let name = node["name"] as? String, !name.isEmpty else { return nil }
                return NexusModCardSummary(
                    modId: id,
                    name: name,
                    summary: (node["summary"] as? String).flatMap { $0.isEmpty ? nil : $0 },
                    version: (node["version"] as? String) ?? "",
                    endorsements: node["endorsements"] as? Int,
                    thumbnailURL: (node["thumbnailUrl"] as? String).flatMap(URL.init(string:)),
                    pictureURL: (node["pictureUrl"] as? String).flatMap(URL.init(string:)),
                    author: node["author"] as? String,
                    categoryName: (node["modCategory"] as? [String: Any])?["name"] as? String
                )
            }
        }

        return (Array(parseNodes("byAuthor").prefix(6)), Array(parseNodes("similar").prefix(6)))
    }

    static func fetchRecommendations(uploaderId: Int?, categoryName: String?, excludingModId: Int,
                                     gameId: Int = stardewGameId) async -> (byAuthor: [NexusModCardSummary], similar: [NexusModCardSummary]) {
        guard let bodyData = recommendationsBody(uploaderId: uploaderId, categoryName: categoryName, gameId: gameId)
        else { return ([], []) }

        var request = URLRequest(url: endpoint)
        request.httpMethod = "POST"
        request.httpBody = bodyData
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("StarHub", forHTTPHeaderField: "User-Agent")
        request.timeoutInterval = 15

        guard let (data, response) = try? await URLSession.shared.data(for: request),
              let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode)
        else { return ([], []) }

        return decodeRecommendations(data, excludingModId: excludingModId)
    }

    // MARK: - Helpers

    static func mergeChangelogs(_ files: [[String: Any]]) -> [String: [String]] {
        let ordered = files.sorted {
            (($0["date"] as? Int) ?? 0) < (($1["date"] as? Int) ?? 0)
        }
        var merged: [String: [String]] = [:]
        for file in ordered {
            guard let version = file["version"] as? String, !version.isEmpty,
                  let lines = file["changelogText"] as? [String], !lines.isEmpty
            else { continue }
            guard let existing = merged[version] else {
                merged[version] = lines
                continue
            }
            if lines != existing {
                merged[version] = existing + lines.filter { !existing.contains($0) }
            }
        }
        return merged
    }

    private static func intValue(_ raw: Any?) -> Int? {
        if let n = raw as? Int { return n }
        if let s = raw as? String { return Int(s) }
        return nil
    }

    private static func int64Value(_ raw: Any?) -> Int64? {
        if let n = raw as? Int64 { return n }
        if let n = raw as? Int { return Int64(n) }
        if let s = raw as? String { return Int64(s) }
        return nil
    }

    private static func parseISO8601(_ raw: String?) -> Date? {
        guard let raw, !raw.isEmpty else { return nil }
        let withFrac = ISO8601DateFormatter()
        withFrac.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        if let d = withFrac.date(from: raw) { return d }
        let plain = ISO8601DateFormatter()
        plain.formatOptions = [.withInternetDateTime]
        return plain.date(from: raw)
    }
}
