//
//  TranscriptStreamView.swift
//  LiveVideoTranslate
//
//  Created by Yordan Tuparov on 31.05.26.
//

import SwiftUI

struct TranscriptStreamView: View {
    let lines: [TranscriptLine]
    var placeholder: String = "Listening…"
    var emphasized: Bool = false

    /// Show translations only
    private var visibleLines: [TranscriptLine] {
        lines.filter { $0.translation != nil }
    }

    /// Pin view to newest text
    private var bottomText: String? {
        visibleLines.last.map { $0.translation ?? $0.source }
    }

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: emphasized ? 14 : 12) {
                    if visibleLines.isEmpty {
                        Text(placeholder)
                            .font(Theme.sans(emphasized ? 17 : 15))
                            .foregroundColor(Theme.faint)
                    } else {
                        ForEach(visibleLines) { line in
                            lineView(line)
                                .id(line.id)
                        }
                    }

                    Color.clear
                        .frame(height: 0)
                        .id("BOTTOM")
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.vertical, emphasized ? 4 : 6)
            }
            .onChange(of: bottomText) { _ in
                withAnimation(.easeOut(duration: 0.2)) {
                    proxy.scrollTo("BOTTOM", anchor: .bottom)
                }
            }
        }
    }

    @ViewBuilder
    private func lineView(_ line: TranscriptLine) -> some View {
        let text = line.translation ?? line.source

        if emphasized {
            VStack(alignment: .leading, spacing: 0) {
                Text(text)
                    .font(Theme.sans(line.isLive ? 21 : 17, .semibold))
                    .foregroundColor(line.isLive ? Theme.text : Theme.sub)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(line.isLive ? 14 : 12)
            .background(line.isLive ? Theme.accentSoft : Theme.card)
            .clipShape(RoundedRectangle(cornerRadius: Theme.radius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: Theme.radius, style: .continuous)
                    .strokeBorder(line.isLive ? Theme.accent : Theme.cardBorder, lineWidth: 1)
            )
            .transition(.move(edge: .top).combined(with: .opacity))
        } else {
            Text(text)
                .font(Theme.sans(16, line.isLive ? .semibold : .regular))
                .foregroundColor(line.isLive ? Theme.text : Theme.sub)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.leading, line.isLive ? 9 : 0)
                .overlay(alignment: .leading) {
                    if line.isLive {
                        Rectangle().fill(Theme.accent).frame(width: 2)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.vertical, 2)
        }
    }
}
