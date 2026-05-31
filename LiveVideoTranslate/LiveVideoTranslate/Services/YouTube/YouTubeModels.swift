//
//  YouTubeModels.swift
//  LiveVideoTranslate
//
//  Created by Yordan Tuparov on 31.05.26.
//

import Foundation

// MARK: search.list

struct YTSearchListResponse: Decodable {
    let items: [YTSearchItem]
}

struct YTSearchItem: Decodable {
    let id: YTSearchItemID
    let snippet: YTSnippet
}

struct YTSearchItemID: Decodable {
    let videoId: String?
}

struct YTSnippet: Decodable {
    let title: String
    let channelTitle: String
    let publishedAt: String?
    let thumbnails: YTThumbnails?
}

struct YTThumbnails: Decodable {
    let medium: YTThumbnail?
    let high: YTThumbnail?
    let `default`: YTThumbnail?

    var best: YTThumbnail? { high ?? medium ?? `default` }
}

struct YTThumbnail: Decodable {
    let url: String
}

// MARK: videos.list

struct YTVideosListResponse: Decodable {
    let items: [YTVideoItem]
}

struct YTVideoItem: Decodable {
    let id: String
    let contentDetails: YTContentDetails?
    let statistics: YTStatistics?
    let snippet: YTSnippet?
}

struct YTContentDetails: Decodable {
    let duration: String?      // ISO-8601, e.g. "PT8M45S"
}

struct YTStatistics: Decodable {
    let viewCount: String?     // numeric string
}

// MARK: - Duration Text

enum ISO8601Duration {
    /// Returns total seconds for a string like "PT1H2M10S", or nil if unparseable.
    static func seconds(from iso: String) -> Int? {
        guard iso.hasPrefix("PT") else { return nil }
        var hours = 0, minutes = 0, secs = 0
        var number = ""
        for ch in iso.dropFirst(2) {
            if ch.isNumber {
                number.append(ch)
            } else {
                let value = Int(number) ?? 0
                switch ch {
                case "H": hours = value
                case "M": minutes = value
                case "S": secs = value
                default: break
                }
                number = ""
            }
        }
        return hours * 3600 + minutes * 60 + secs
    }

    /// "PT1H2M10S" -> "1:02:10", "PT8M45S" -> "8:45".
    static func formatted(from iso: String) -> String {
        guard let total = seconds(from: iso) else { return "" }
        return format(seconds: total)
    }

    static func format(seconds total: Int) -> String {
        let h = total / 3600
        let m = (total % 3600) / 60
        let s = total % 60
        if h > 0 {
            return String(format: "%d:%02d:%02d", h, m, s)
        }
        return String(format: "%d:%02d", m, s)
    }
}
