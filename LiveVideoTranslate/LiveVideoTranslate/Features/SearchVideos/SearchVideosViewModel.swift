//
//  SearchVideosViewModel.swift
//  LiveVideoTranslate
//
//  Created by Yordan Tuparov on 31.05.26.
//

import SwiftUI
import Combine

@MainActor
final class SearchVideosViewModel: ObservableObject {
    @Published var query = ""
    @Published var results: [YouTubeVideo] = []
    @Published var isLoading = false
    @Published var errorMessage: String?

    private let service = YouTubeSearchService()
    private var searchTask: Task<Void, Never>?

    // Minimum characters before we spend API quota.
    private let minQueryLength = 2
    private let debounceNanos: UInt64 = 300_000_000  // 300ms

    var trimmedQuery: String {
        query.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    // Call on every keystroke; debounces and runs the search.
    func queryChanged() {
        searchTask?.cancel()
        let q = trimmedQuery

        guard q.count >= minQueryLength else {
            results = []
            errorMessage = nil
            isLoading = false
            return
        }

        searchTask = Task { [weak self] in
            guard let self else { return }
            try? await Task.sleep(nanoseconds: self.debounceNanos)
            if Task.isCancelled { return }
            await self.runSearch(q)
        }
    }

    func runSearchNow() {
        searchTask?.cancel()
        let q = trimmedQuery
        guard q.count >= minQueryLength else { return }
        searchTask = Task { [weak self] in
            await self?.runSearch(q)
        }
    }

    private func runSearch(_ q: String) async {
        isLoading = true
        errorMessage = nil
        do {
            let videos = try await service.search(query: q)
            if Task.isCancelled { return }
            results = videos
            if videos.isEmpty { errorMessage = "No videos found for “\(q)”." }
        } catch {
            if Task.isCancelled { return }
            results = []
            errorMessage = (error as? YouTubeError)?.errorDescription ?? error.localizedDescription
        }
        isLoading = false
    }
}
