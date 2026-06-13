//
//  VideoPlayerArea.swift
//  LiveVideoTranslate
//
//  Created by Yordan Tuparov on 31.05.26.
//

import SwiftUI
import YouTubePlayerKit
import Combine

struct VideoEmptyState: View {
    var onSearch: () -> Void

    var body: some View {
        RoundedRectangle(cornerRadius: Theme.radiusLg, style: .continuous)
            .fill(Theme.card)
            .aspectRatio(16.0 / 9.0, contentMode: .fit)
            .overlay {
                VStack(spacing: 14) {
                    Text("NO VIDEO LOADED")
                        .font(Theme.mono(10.5))
                        .tracking(2)
                        .foregroundColor(Theme.ghost)
                    Button(action: onSearch) {
                        HStack(spacing: 8) {
                            Image(systemName: "magnifyingglass")
                            Text("Search a video")
                        }
                        .font(Theme.sans(14.5, .semibold))
                        .foregroundColor(.white)
                        .padding(.horizontal, 18)
                        .padding(.vertical, 11)
                        .background(Theme.accent)
                        .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)
                }
            }
            .overlay(
                RoundedRectangle(cornerRadius: Theme.radiusLg, style: .continuous)
                    .strokeBorder(style: StrokeStyle(lineWidth: 1, dash: [5]))
                    .foregroundColor(Theme.hairline)
            )
    }
}

struct YouTubePlayerContainer: View {
    @StateObject private var player: YouTubePlayer
    private let onFullscreenChange: (Bool) -> Void

    init(videoID: String, onFullscreenChange: @escaping (Bool) -> Void = { _ in }) {
        _player = StateObject(wrappedValue: YouTubePlayer(source: .video(id: videoID)))
        self.onFullscreenChange = onFullscreenChange
    }

    var body: some View {
        YouTubePlayerView(player)
            .aspectRatio(16.0 / 9.0, contentMode: .fit)
            .clipShape(RoundedRectangle(cornerRadius: Theme.radiusLg, style: .continuous))
            .onReceive(player.fullscreenStatePublisher.receive(on: DispatchQueue.main)) { state in
                onFullscreenChange(state.isFullscreen)
            }
    }
}

