//
//  YouTubeVideo.swift
//  LiveVideoTranslate
//
//  Created by Yordan Tuparov on 31.05.26.
//

import Foundation

struct YouTubeVideo: Identifiable, Equatable {
    let id: String
    let title: String
    let channelTitle: String
    let thumbnailURL: URL?
    let durationText: String
    let viewCountText: String
    let ageText: String
    var verified: Bool = false

    static func == (lhs: YouTubeVideo, rhs: YouTubeVideo) -> Bool { lhs.id == rhs.id }
}
