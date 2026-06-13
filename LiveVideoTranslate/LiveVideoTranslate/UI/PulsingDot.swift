//
//  PulsingDot.swift
//  LiveVideoTranslate
//
//  Created by Yordan Tuparov on 31.05.26.
//

import SwiftUI

struct PulsingDot: View {
    var size: CGFloat = 8
    var color: Color = Theme.accent
    @State private var animating = false

    var body: some View {
        ZStack {
            Circle()
                .fill(color.opacity(0.5))
                .frame(width: size, height: size)
                .scaleEffect(animating ? 2.6 : 1)
                .opacity(animating ? 0 : 0.55)
            Circle()
                .fill(color)
                .frame(width: size, height: size)
        }
        .onAppear {
            withAnimation(.easeOut(duration: 1.4).repeatForever(autoreverses: false)) {
                animating = true
            }
        }
    }
}
