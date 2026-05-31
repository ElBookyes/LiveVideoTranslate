//
//  Theme.swift
//  LiveVideoTranslate
//
//  Created by Yordan Tuparov on 31.05.26.
//

import SwiftUI

enum Theme {
    // MARK: Colors
    static let appBg      = Color(hex: 0x040404)
    static let accent     = Color(hex: 0xFF0000)
    static let text       = Color.white
    static let sub        = Color.white.opacity(0.62)
    static let faint      = Color.white.opacity(0.40)
    static let ghost      = Color.white.opacity(0.26)

    static let card        = Color.white.opacity(0.022)
    static let cardBorder  = Color.white.opacity(0.07)
    static let hairline    = Color.white.opacity(0.07)
    static let accentSoft  = Color(red: 1, green: 0, blue: 0).opacity(0.10)

    /// background glow.
    static let glowRed = Color(hex: 0x950101)

    // MARK: Radius
    static let radius: CGFloat   = 16
    static let radiusLg: CGFloat = 24
    static let buttonRadius: CGFloat = 999

    // MARK: Fonts
    static let useGeist = false

    static func sans(_ size: CGFloat, _ weight: Font.Weight = .regular) -> Font {
        useGeist ? .custom("Geist", size: size).weight(weight)
                 : .system(size: size, weight: weight)
    }

    static func mono(_ size: CGFloat, _ weight: Font.Weight = .medium) -> Font {
        useGeist ? .custom("Geist Mono", size: size).weight(weight)
                 : .system(size: size, weight: weight, design: .monospaced)
    }
}

extension Color {
    /// Initialize from a 0xRRGGBB hex literal.
    init(hex: UInt32, opacity: Double = 1) {
        let r = Double((hex >> 16) & 0xFF) / 255
        let g = Double((hex >> 8) & 0xFF) / 255
        let b = Double(hex & 0xFF) / 255
        self.init(.sRGB, red: r, green: g, blue: b, opacity: opacity)
    }
}
