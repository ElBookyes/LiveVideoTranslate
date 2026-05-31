//
//  RecentSearchesStore.swift
//  LiveVideoTranslate
//
//  Created by Yordan Tuparov on 31.05.26.
//

import Foundation

enum RecentSearchesStore {
    private static let key = "recentSearches"
    private static let seed = ["espresso recipe", "old town walk", "learn bulgarian"]

    static func load() -> [String] {
        if let stored = UserDefaults.standard.array(forKey: key) as? [String] {
            return stored
        }
        return seed
    }

    static func save(_ terms: [String]) {
        UserDefaults.standard.set(terms, forKey: key)
    }
}
