//
//  ResultRow.swift
//  LiveVideoTranslate
//
//  Created by Yordan Tuparov on 31.05.26.
//

import SwiftUI

struct VideoThumbnail: View {
    let url: URL?
    var duration: String = ""
    var cornerRadius: CGFloat = Theme.radius

    var body: some View {
        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
            .fill(Theme.card)
            .aspectRatio(16.0 / 9.0, contentMode: .fit)
            .overlay {
                AsyncImage(url: url) { phase in
                    switch phase {
                    case .success(let image):
                        image.resizable().scaledToFill()
                    case .failure:
                        Image(systemName: "play.rectangle")
                            .font(.system(size: 22))
                            .foregroundColor(Theme.ghost)
                    default:
                        Color.clear
                    }
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(Theme.cardBorder, lineWidth: 1)
            )
            .overlay(alignment: .bottomTrailing) {
                if !duration.isEmpty {
                    Text(duration)
                        .font(Theme.mono(11, .medium))
                        .foregroundColor(.white)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Color.black.opacity(0.78))
                        .clipShape(RoundedRectangle(cornerRadius: 5, style: .continuous))
                        .padding(6)
                }
            }
    }
}

struct VerifiedTick: View {
    var body: some View {
        Image(systemName: "checkmark.seal.fill")
            .font(.system(size: 12))
            .foregroundColor(Theme.faint)
    }
}

struct ResultRow: View {
    let video: YouTubeVideo
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(alignment: .top, spacing: 13) {
                VideoThumbnail(url: video.thumbnailURL, duration: video.durationText)
                    .frame(width: 150)

                VStack(alignment: .leading, spacing: 0) {
                    Text(video.title)
                        .font(Theme.sans(15, .semibold))
                        .foregroundColor(Theme.text)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)

                    HStack(spacing: 5) {
                        Text(video.channelTitle)
                            .font(Theme.sans(12.5))
                            .foregroundColor(Theme.sub)
                            .lineLimit(1)
                        if video.verified { VerifiedTick() }
                    }
                    .padding(.top, 6)

                    if !video.viewCountText.isEmpty || !video.ageText.isEmpty {
                        Text(metaLine)
                            .font(Theme.sans(12.5))
                            .foregroundColor(Theme.faint)
                            .padding(.top, 2)
                            .lineLimit(1)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.vertical, 10)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private var metaLine: String {
        [video.viewCountText, video.ageText]
            .filter { !$0.isEmpty }
            .joined(separator: " · ")
    }
}
