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

    /// True while the scroll is resting at the top. We only re-pin to the newest line
    /// when the user is already at the top — once they scroll down to read older text,
    /// new captions won't yank them back.
    @State private var atTop = true

    /// Show translations only
    private var visibleLines: [TranscriptLine] {
        lines.filter { $0.translation != nil }
    }

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: emphasized ? 14 : 12) {
                    Color.clear
                        .frame(height: 0)
                        .id("TOP")
                        .background(
                            GeometryReader { geo in
                                Color.clear.preference(
                                    key: TranscriptTopOffsetKey.self,
                                    value: geo.frame(in: .named("transcriptScroll")).minY
                                )
                            }
                        )

                    if visibleLines.isEmpty {
                        Text(placeholder)
                            .font(Theme.sans(emphasized ? 17 : 15))
                            .foregroundColor(Theme.faint)
                    } else {
                        ForEach(visibleLines.reversed()) { line in
                            lineView(line)
                                .id(line.id)
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.vertical, emphasized ? 4 : 6)
            }
            .coordinateSpace(name: "transcriptScroll")
            .onPreferenceChange(TranscriptTopOffsetKey.self) { minY in
                atTop = minY > -12
            }
            .onChange(of: visibleLines.last?.id) { _ in
                guard atTop else { return }
                proxy.scrollTo("TOP", anchor: .top)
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

private struct TranscriptTopOffsetKey: PreferenceKey {
    static var defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = nextValue()
    }
}
