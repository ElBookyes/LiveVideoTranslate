//
//  SharedData.swift
//  LiveVideoTranslate
//
//  Created by Yordan Tuparov on 5.04.26.
//

import Foundation

class SharedData {
    static let defaultsGroup: UserDefaults? = UserDefaults(suiteName: Constants.appGroupId)
    
    enum Keys: String {
        case areProcessesCommunicating = "areProcessesCommunicating"
        case testNumber = "testNumber"
        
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
}
