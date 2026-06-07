//
//  Language.swift
//  LiveVideoTranslate
//
//  Created by Yordan Tuparov on 31.05.26.
//

import Foundation

struct Language: Identifiable, Equatable, Hashable {
    let code: String      // e.g. "EN"
    let name: String      // e.g. "English"
    let native: String    // e.g. "English"
    let flag: String      // emoji flag

    var id: String { code }

    var whisperCode: String {
        switch code {
        case "JP": return "ja"
        case "KR": return "ko"
        case "CN": return "zh"
        case "GR": return "el"
        default:   return code.lowercased()
        }
    }

    /// Some languages need a regional variant as a target.
    var deepLTargetCode: String {
        switch code {
        case "EN": return "EN-US"
        case "PT": return "PT-PT"
        case "JP": return "JA"
        case "KR": return "KO"
        case "CN": return "ZH"
        case "GR": return "EL"
        default:   return code.uppercased()
        }
    }

    static let all: [Language] = [
        Language(code: "EN", name: "English",    native: "English",   flag: "🇬🇧"),
        Language(code: "BG", name: "Bulgarian",  native: "Български",  flag: "🇧🇬"),
        Language(code: "ES", name: "Spanish",    native: "Español",    flag: "🇪🇸"),
        Language(code: "DE", name: "German",     native: "Deutsch",    flag: "🇩🇪"),
        Language(code: "FR", name: "French",     native: "Français",   flag: "🇫🇷"),
        Language(code: "IT", name: "Italian",    native: "Italiano",   flag: "🇮🇹"),
        Language(code: "PT", name: "Portuguese", native: "Português",  flag: "🇵🇹"),
        Language(code: "RU", name: "Russian",    native: "Русский",    flag: "🇷🇺"),
        Language(code: "UK", name: "Ukrainian",  native: "Українська", flag: "🇺🇦"),
        Language(code: "TR", name: "Turkish",    native: "Türkçe",     flag: "🇹🇷"),
        Language(code: "GR", name: "Greek",      native: "Ελληνικά",   flag: "🇬🇷"),
        Language(code: "PL", name: "Polish",     native: "Polski",     flag: "🇵🇱"),
        Language(code: "JP", name: "Japanese",   native: "日本語",       flag: "🇯🇵"),
        Language(code: "KR", name: "Korean",     native: "한국어",        flag: "🇰🇷"),
        Language(code: "CN", name: "Chinese",    native: "中文",         flag: "🇨🇳"),
        Language(code: "AR", name: "Arabic",     native: "العربية",     flag: "🇸🇦"),
    ]

    static func byCode(_ code: String) -> Language {
        all.first { $0.code == code } ?? all[0]
    }

    static let english   = byCode("EN")
    static let bulgarian = byCode("BG")
}
