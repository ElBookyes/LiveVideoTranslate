//
//  YouTubeSearchService.swift
//  LiveVideoTranslate
//
//  Created by Yordan Tuparov on 31.05.26.
//

import Foundation

enum YouTubeError: LocalizedError {
    case missingKey
    case quotaExceeded
    case http(Int)
    case decoding(Error)
    case network(Error)

    var errorDescription: String? {
        switch self {
        case .missingKey:    return "No YouTube API key configured."
        case .quotaExceeded: return "Daily search limit reached. Try again later."
        case .http(let c):   return "Search failed (HTTP \(c))."
        case .decoding:      return "Couldn't read search results."
        case .network:       return "Network error. Check your connection."
        }
    }
}

struct YouTubeSearchService {
    private let base = "https://www.googleapis.com/youtube/v3"
    private let session: URLSession

    init(session: URLSession = .shared) {
        self.session = session
    }

    // Search YouTube and return enriched videos (with duration + view counts).
    func search(query: String, maxResults: Int = 20) async throws -> [YouTubeVideo] {
        let key = AppSecrets.youTubeAPIKey
        guard !key.isEmpty else { throw YouTubeError.missingKey }

        let search = try await searchList(query: query, maxResults: maxResults, key: key)
        let ids = search.items.compactMap { $0.id.videoId }
        guard !ids.isEmpty else { return [] }

        let details = try await videosList(ids: ids, key: key)
        let detailsByID = Dictionary(uniqueKeysWithValues: details.items.map { ($0.id, $0) })

        return search.items.compactMap { item -> YouTubeVideo? in
            guard let id = item.id.videoId else { return nil }
            let detail = detailsByID[id]
            let durationISO = detail?.contentDetails?.duration ?? ""
            let viewsRaw = detail?.statistics?.viewCount
            let thumbURLString = item.snippet.thumbnails?.best?.url
            return YouTubeVideo(
                id: id,
                title: item.snippet.title.decodingHTMLEntities(),
                channelTitle: item.snippet.channelTitle.decodingHTMLEntities(),
                thumbnailURL: thumbURLString.flatMap { URL(string: $0) },
                durationText: ISO8601Duration.formatted(from: durationISO),
                viewCountText: YouTubeFormat.views(from: viewsRaw),
                ageText: YouTubeFormat.age(fromISO: item.snippet.publishedAt)
            )
        }
    }

    // MARK: - Requests

    private func searchList(query: String, maxResults: Int, key: String) async throws -> YTSearchListResponse {
        var comps = URLComponents(string: "\(base)/search")!
        comps.queryItems = [
            .init(name: "part", value: "snippet"),
            .init(name: "type", value: "video"),
            .init(name: "maxResults", value: String(maxResults)),
            .init(name: "q", value: query),
            .init(name: "key", value: key),
        ]
        return try await get(comps.url!)
    }

    private func videosList(ids: [String], key: String) async throws -> YTVideosListResponse {
        var comps = URLComponents(string: "\(base)/videos")!
        comps.queryItems = [
            .init(name: "part", value: "contentDetails,statistics"),
            .init(name: "id", value: ids.joined(separator: ",")),
            .init(name: "key", value: key),
        ]
        return try await get(comps.url!)
    }

    private func get<T: Decodable>(_ url: URL) async throws -> T {
        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.data(from: url)
        } catch {
            throw YouTubeError.network(error)
        }
        if let http = response as? HTTPURLResponse, !(200...299).contains(http.statusCode) {
            if http.statusCode == 403 { throw YouTubeError.quotaExceeded }
            throw YouTubeError.http(http.statusCode)
        }
        do {
            return try JSONDecoder().decode(T.self, from: data)
        } catch {
            throw YouTubeError.decoding(error)
        }
    }
}

// MARK: - Formatting helpers

enum YouTubeFormat {
    static func views(from raw: String?) -> String {
        guard let raw, let n = Int(raw) else { return "" }
        return "\(compact(n)) views"
    }

    /// 1_234_567 -> "1.2M"
    static func compact(_ n: Int) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        switch n {
        case 1_000_000_000...:
            return trim(Double(n) / 1_000_000_000) + "B"
        case 1_000_000...:
            return trim(Double(n) / 1_000_000) + "M"
        case 1_000...:
            return trim(Double(n) / 1_000) + "K"
        default:
            return String(n)
        }
    }

    private static func trim(_ v: Double) -> String {
        let rounded = (v * 10).rounded() / 10
        return rounded == rounded.rounded()
            ? String(Int(rounded))
            : String(format: "%.1f", rounded)
    }

    static func age(fromISO iso: String?) -> String {
        guard let iso else { return "" }
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        var date = formatter.date(from: iso)
        if date == nil {
            formatter.formatOptions = [.withInternetDateTime]
            date = formatter.date(from: iso)
        }
        guard let date else { return "" }
        let rel = RelativeDateTimeFormatter()
        rel.unitsStyle = .full
        return rel.localizedString(for: date, relativeTo: Date())
    }
}

private extension String {
    /// Lightweight decode of the few HTML entities YouTube returns in titles.
    func decodingHTMLEntities() -> String {
        var s = self
        let map = ["&amp;": "&", "&quot;": "\"", "&#39;": "'", "&apos;": "'",
                   "&lt;": "<", "&gt;": ">", "&#x27;": "'"]
        for (k, v) in map { s = s.replacingOccurrences(of: k, with: v) }
        return s
    }
}
