//
//  CaptionBox.swift
//  LiveVideoTranslate
//
//  Created by Yordan Tuparov on 31.05.26.
//

import SwiftUI

struct CaptionBox: View {
    let lines: [TranscriptLine]
    let source: String
    let target: String

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                PulsingDot()
                Text("Live translation")
                    .font(Theme.sans(12.5, .semibold))
                    .foregroundColor(Theme.text)
                Spacer()
                Text("\(source) → \(target)")
                    .font(Theme.mono(11))
                    .foregroundColor(Theme.faint)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 13)

            Hairline()

            TranscriptStreamView(lines: lines)
                .padding(.horizontal, 16)
                .padding(.bottom, 14)
                .frame(height: 232)
                .mask(
                    LinearGradient(
                        colors: [.black, .clear],
                        startPoint: .init(x: 0.5, y: 0.92),
                        endPoint: .bottom
                    )
                )
        }
        .cardStyle()
    }
}
