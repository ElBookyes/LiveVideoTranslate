//
//  Waveform.swift
//  LiveVideoTranslate
//
//  Created by Yordan Tuparov on 31.05.26.
//

import SwiftUI

struct Waveform: View {
    var active: Bool
    private let bars = 28

    var body: some View {
        TimelineView(.animation(minimumInterval: 0.09, paused: !active)) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate
            HStack(spacing: 3) {
                ForEach(0..<bars, id: \.self) { i in
                    Capsule()
                        .fill(active ? Theme.accent : Theme.ghost)
                        .frame(width: 3, height: height(i: i, t: t))
                        .opacity(active ? (0.5 + Double(i % 5) / 8) : 1)
                }
            }
            .frame(height: 30)
        }
    }

    private func height(i: Int, t: TimeInterval) -> CGFloat {
        guard active else { return 4 }
        let phase = t * 6 + Double(i) * 0.55
        let wave = (sin(phase) + 1) / 2   // 0...1
        return 6 + CGFloat(wave) * 24     // 6...30
    }
}
