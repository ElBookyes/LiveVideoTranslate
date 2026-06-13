//
//  AppState.swift
//  LiveVideoTranslate
//
//  Created by Yordan Tuparov on 31.05.26.
//

import Foundation
import SwiftUI
import Combine

@MainActor
final class AppState: ObservableObject {
    @Published var selectedTab: Tab = .video
    @Published var selectedVideo: YouTubeVideo?

    @Published var sourceLanguage: Language = .english
    @Published var targetLanguage: Language = .bulgarian

    @Published var presentingSearch = false
    @Published var presentingLanguage = false

    @Published var recentSearches: [String] = RecentSearchesStore.load()

    func pick(video: YouTubeVideo) {
        selectedVideo = video
        selectedTab = .video
        presentingSearch = false
    }

    func applyLanguages(source: Language, target: Language) {
        sourceLanguage = source
        targetLanguage = target
        presentingLanguage = false
    }

    func addRecentSearch(_ term: String) {
        let trimmed = term.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        recentSearches.removeAll { $0.caseInsensitiveCompare(trimmed) == .orderedSame }
        recentSearches.insert(trimmed, at: 0)
        recentSearches = Array(recentSearches.prefix(8))
        RecentSearchesStore.save(recentSearches)
    }

    func removeRecentSearch(_ term: String) {
        recentSearches.removeAll { $0 == term }
        RecentSearchesStore.save(recentSearches)
    }

    func clearRecentSearches() {
        recentSearches = []
        RecentSearchesStore.save(recentSearches)
    }
}

enum Tab: String, CaseIterable, Identifiable {
    case video
    case voice

    var id: String { rawValue }

    var title: String {
        switch self {
        case .video: return "Video"
        case .voice: return "Voice"
        }
    }
}
