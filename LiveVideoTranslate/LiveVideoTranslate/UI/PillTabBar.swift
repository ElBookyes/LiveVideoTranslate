//
//  PillTabBar.swift
//  LiveVideoTranslate
//
//  Created by Yordan Tuparov on 31.05.26.
//

import SwiftUI

struct PillTabBar: View {
    @Binding var active: Tab

    var body: some View {
        HStack(spacing: 6) {
            ForEach(Tab.allCases) { tab in
                item(tab)
            }
        }
        .padding(6)
        .background(
            Capsule()
                .fill(Color(hex: 0x180909).opacity(0.78))
                .background(BlurView().clipShape(Capsule()))
        )
        .overlay(Capsule().strokeBorder(Theme.hairline, lineWidth: 1))
        .shadow(color: .black.opacity(0.5), radius: 20, y: 12)
        .padding(.bottom, 12)
    }

    @ViewBuilder
    private func item(_ tab: Tab) -> some View {
        let on = active == tab
        Button {
            withAnimation(.easeInOut(duration: 0.18)) { active = tab }
        } label: {
            VStack(spacing: 4) {
                Image(systemName: icon(tab))
                    .font(.system(size: 21, weight: on ? .semibold : .regular))
                Text(tab.title)
                    .font(Theme.sans(10.5, on ? .bold : .semibold))
            }
            .foregroundColor(on ? .white : Theme.faint)
            .padding(.horizontal, 26)
            .padding(.vertical, 9)
            .background(on ? Theme.accent : Color.clear)
            .clipShape(Capsule())
            .shadow(color: on ? Theme.accent.opacity(0.5) : .clear, radius: 8, y: 6)
        }
        .buttonStyle(.plain)
    }

    private func icon(_ tab: Tab) -> String {
        switch tab {
        case .video: return "play.rectangle.fill"
        case .voice: return "mic.fill"
        }
    }
}
