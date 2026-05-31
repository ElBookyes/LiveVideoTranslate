//
//  AppSecrets.swift
//  LiveVideoTranslate
//
//  Created by Yordan Tuparov on 31.05.26.
//

import Foundation

enum AppSecrets {
    static var youTubeAPIKey: String {
        let key = (Bundle.main.object(forInfoDictionaryKey: "YouTubeAPIKey") as? String)
            ?? (Bundle.main.object(forInfoDictionaryKey: "API_KEY") as? String)
            ?? ""
        return key.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
