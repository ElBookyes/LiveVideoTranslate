//
//  AppSecrets.swift
//  LiveVideoTranslate
//
//  Created by Yordan Tuparov on 31.05.26.
//

import Foundation

enum AppSecrets {
    static var youTubeAPIKey: String {
        let key = (Bundle.main.object(forInfoDictionaryKey: "API_KEY") as? String)
            ?? ""
        return key.trimmingCharacters(in: .whitespacesAndNewlines)
    }
    static var apiSecret: String {
        let key = (Bundle.main.object(forInfoDictionaryKey: "API_SECRET") as? String)
            ?? ""
        return key.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
