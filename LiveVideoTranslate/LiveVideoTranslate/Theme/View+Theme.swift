//
//  View+Theme.swift
//  LiveVideoTranslate
//
//  Created by Yordan Tuparov on 31.05.26.
//

import SwiftUI

extension View {
    func spotlightBackground() -> some View {
        background(SpotlightBackground().ignoresSafeArea())
    }

    func cardStyle(radius: CGFloat = Theme.radius) -> some View {
        background(Theme.card)
            .clipShape(RoundedRectangle(cornerRadius: radius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .strokeBorder(Theme.cardBorder, lineWidth: 1)
            )
    }
}

struct SpotlightBackground: View {
    var body: some View {
        ZStack {
            Theme.appBg
            // radial-gradient(120% 80% at 50% -10%, rgba(149,1,1,0.22) 0%, clear 45%)
            GeometryReader { geo in
                RadialGradient(
                    gradient: Gradient(colors: [Theme.glowRed.opacity(0.22), .clear]),
                    center: UnitPoint(x: 0.5, y: -0.10),
                    startRadius: 0,
                    endRadius: max(geo.size.width, geo.size.height) * 0.95
                )
            }
        }
    }
}

struct Hairline: View {
    var body: some View {
        Rectangle()
            .fill(Theme.hairline)
            .frame(height: 1)
    }
}
