//
//  SharedData.swift
//  LiveVideoTranslate
//
//  Created by Yordan Tuparov on 5.04.26.
//

import Foundation

class SharedData {
    static let defaultsGroup: UserDefaults? = UserDefaults(suiteName: ProcessConstants.appGroupId)
    
    enum Keys: String {
        case areProcessesCommunicating = "areProcessesCommunicating"
        case testNumber = "testNumber"
        case isBroadcastActive = "isBroadcastActive"
        case broadcastAudioWriteOffset = "broadcastAudioWriteOffset"
        
        var key: String {
            switch self {
            default: self.rawValue
            }
        }
    }
    
    static var areProcessesCommunicating: Bool {
        get {
            defaultsGroup?.bool(forKey: Keys.areProcessesCommunicating.key) ?? false
        } set {
            defaultsGroup?.set(newValue, forKey: Keys.areProcessesCommunicating.key)
        }
    }
    
    static var testNumber: Int {
        get {
            defaultsGroup?.integer(forKey: Keys.testNumber.key) ?? 0
        } set {
            defaultsGroup?.set(newValue, forKey: Keys.testNumber.key)
        }
    }
    
    static var isBroadcastActive: Bool {
        get {
            defaultsGroup?.bool(forKey: Keys.isBroadcastActive.key) ?? false
        } set {
            defaultsGroup?.set(newValue, forKey: Keys.isBroadcastActive.key)
            defaultsGroup?.synchronize()
        }
    }
    
    static var broadcastAudioWriteOffset: Int64 {
        get {
            Int64(defaultsGroup?.integer(forKey: Keys.broadcastAudioWriteOffset.key) ?? 0)
        } set {
            defaultsGroup?.set(Int(newValue), forKey: Keys.broadcastAudioWriteOffset.key)
            defaultsGroup?.synchronize()
        }
    }
    
    static var sharedAudioFileURL: URL? {
        guard let container = FileManager.default.containerURL(
            forSecurityApplicationGroupIdentifier: ProcessConstants.appGroupId
        ) else { return nil }
        return container.appendingPathComponent("broadcast_audio.pcm")
    }
}
