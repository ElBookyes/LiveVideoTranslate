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

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: emphasized ? 14 : 12) {
                    if lines.isEmpty {
                        Text(placeholder)
                            .font(Theme.sans(emphasized ? 17 : 15))
                            .foregroundColor(Theme.faint)
                            .id("placeholder")
                    } else {
                        ForEach(lines) { line in
                            lineView(line)
                                .id(line.id)
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.vertical, emphasized ? 4 : 6)
            }
            .onChange(of: lines.last?.id) { _ in
                withAnimation(.easeOut(duration: 0.25)) {
                    if let last = lines.last {
                        proxy.scrollTo(last.id, anchor: .bottom)
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func lineView(_ line: TranscriptLine) -> some View {
        if emphasized {
            VStack(alignment: .leading, spacing: 0) {
                Text(line.text)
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
            .transition(.move(edge: .bottom).combined(with: .opacity))
        } else {
            Text(line.text)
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

