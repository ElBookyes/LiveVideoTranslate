//
//  YouTubeSearchService.swift
//  LiveVideoTranslate
//
//  Created by Yordan Tuparov on 31.05.26.
//

import Foundation

enum YouTubeError: LocalizedError {
    case unauthorized
    case quotaExceeded
    case http(Int)
    case decoding(Error)
    case network(Error)

    var errorDescription: String? {
        switch self {
        case .unauthorized:  return "The server rejected the request."
        case .quotaExceeded: return "Daily search limit reached. Try again later."
        case .http(let c):   return "Search failed (HTTP \(c))."
        case .decoding:      return "Couldn't read search results."
        case .network:       return "Network error. Check your connection."
        }
    }
}

struct YouTubeSearchService {
    private let baseURL = URL(string: GlobalConstants.baseURL)!
    private let session: URLSession

    init(session: URLSession = .shared) {
        self.session = session
    }

    func search(query: String, maxResults: Int = 20) async throws -> [YouTubeVideo] {
        var comps = URLComponents(
            url: baseURL.appendingPathComponent("youtube/search"),
            resolvingAgainstBaseURL: false
        )!
        comps.queryItems = [
            .init(name: "q", value: query),
            .init(name: "max_results", value: String(maxResults)),
        ]

        var request = URLRequest(url: comps.url!)
        request.setValue(AppSecrets.apiSecret, forHTTPHeaderField: "X-API-Key")

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.data(for: request)
        } catch {
            throw YouTubeError.network(error)
        }

        if let http = response as? HTTPURLResponse, !(200...299).contains(http.statusCode) {
            switch http.statusCode {
            case 401: throw YouTubeError.unauthorized
            case 429: throw YouTubeError.quotaExceeded
            default:  throw YouTubeError.http(http.statusCode)
            }
        }

        do {
            let decoder = JSONDecoder()
            decoder.keyDecodingStrategy = .convertFromSnakeCase
            return try decoder.decode(SearchResponse.self, from: data).items.map(\.asVideo)
        } catch {
            throw YouTubeError.decoding(error)
        }
    }

    private struct SearchResponse: Decodable { let items: [Item] }

    private struct Item: Decodable {
        let id: String
        let title: String
        let channelTitle: String
        let thumbnailUrl: String?
        let durationText: String
        let viewCountText: String
        let ageText: String
        let verified: Bool

        var asVideo: YouTubeVideo {
            YouTubeVideo(
                id: id,
                title: title,
                channelTitle: channelTitle,
                thumbnailURL: thumbnailUrl.flatMap { URL(string: $0) },
                durationText: durationText,
                viewCountText: viewCountText,
                ageText: ageText,
                verified: verified
            )
        }
    }
}
