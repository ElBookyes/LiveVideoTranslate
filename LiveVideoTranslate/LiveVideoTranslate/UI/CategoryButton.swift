//
//  CategoryButton.swift
//  LiveVideoTranslate
//
//  Created by Yordan Tuparov on 31.05.26.
//

import SwiftUI

struct VideoCategory: Identifiable {
    let id: String
    let label: String
    let count: String

    static let all: [VideoCategory] = [
        .init(id: "trending", label: "Trending", count: "2.4k"),
        .init(id: "news",     label: "News",      count: "1.2k"),
        .init(id: "learn",    label: "Education", count: "640"),
        .init(id: "travel",   label: "Travel",    count: "1.8k"),
        .init(id: "food",     label: "Food",      count: "720"),
        .init(id: "sport",    label: "Sport",     count: "530"),
        .init(id: "tech",     label: "Tech",      count: "910"),
    ]
}

struct CategoryButton: View {
    let label: String
    let count: String
    let active: Bool
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                Text(label)
                    .font(Theme.sans(13.5, .semibold))
                Text(count)
                    .font(Theme.mono(11))
                    .opacity(active ? 0.8 : 0.5)
            }
            .foregroundColor(active ? .white : Theme.text)
            .padding(.horizontal, 15)
            .padding(.vertical, 10)
            .background(active ? Theme.accent : Theme.card)
            .clipShape(Capsule())
            .overlay(
                Capsule().strokeBorder(active ? Theme.accent : Theme.cardBorder, lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }
}

struct CategoryButtons: View {
    @Binding var selected: String

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 9) {
                ForEach(VideoCategory.all) { cat in
                    CategoryButton(label: cat.label, count: cat.count, active: cat.id == selected) {
                        selected = cat.id
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 4)
        }
    }
}

