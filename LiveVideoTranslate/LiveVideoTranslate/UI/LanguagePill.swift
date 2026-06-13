//
//  LanguagePill.swift
//  LiveVideoTranslate
//
//  Created by Yordan Tuparov on 31.05.26.
//

import SwiftUI

struct LanguagePill: View {
    let source: String
    let target: String
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 9) {
                Text(source)
                    .font(Theme.sans(13, .semibold))
                    .foregroundColor(Theme.text)
                Image(systemName: "arrow.left.arrow.right")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(Theme.accent)
                Text(target)
                    .font(Theme.sans(13, .semibold))
                    .foregroundColor(Theme.text)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .cardStyle(radius: Theme.buttonRadius)
        }
        .buttonStyle(.plain)
    }
}
