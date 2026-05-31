//
//  SearchBarButton.swift
//  LiveVideoTranslate
//
//  Created by Yordan Tuparov on 31.05.26.
//

import SwiftUI

struct SearchBarButton: View {
    var placeholder: String = "Search videos to translate"
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 18, weight: .semibold))
                Text(placeholder)
                    .font(Theme.sans(16.5))
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .foregroundColor(Theme.faint)
            .padding(.horizontal, 16)
            .frame(height: 52)
            .cardStyle(radius: Theme.buttonRadius)
        }
        .buttonStyle(.plain)
    }
}
