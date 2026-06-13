//
//  GlobalConstants.swift
//  LiveVideoTranslate
//
//  Created by Yordan Tuparov on 5.04.26.
//

import Foundation

enum ProcessConstants {
    static let appGroupId = "group.LVT.LiveVideoTranslate.sharedAudio"
    static let audioExtensionId = "LVT.LiveVideoTranslate.audioFlow"
}

enum APIConstants {
    static let baseURL = "https://python-translate-production.up.railway.app"
    static var apiSecret: String {
        let key = (Bundle.main.object(forInfoDictionaryKey: "API_SECRET") as? String)
            ?? ""
        return key.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}

extension Notification.Name {
    static let broadcastDidStart = Notification.Name("LVT.broadcast.didStart.local")
    static let broadcastDidFinish = Notification.Name("LVT.broadcast.didFinish.local")
}
