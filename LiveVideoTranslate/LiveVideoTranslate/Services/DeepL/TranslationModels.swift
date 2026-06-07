//
//  TranslationModels.swift
//  LiveVideoTranslate
//
//  Created by Yordan Tuparov on 7.06.26.
//

import Foundation

// MARK: - Models

struct TranslateRequest: Encodable {
    let text: String
    let targetLang: String          // e.g. "DE", "FR", "JA", "EN-US"
    let sourceLang: String?         // optional; omit to let DeepL auto-detect
}

struct TranslateResponse: Decodable {
    let translatedText: String
    let detectedSourceLang: String
}

struct UsageResponse: Decodable {
    let characterCount: Int
    let characterLimit: Int
}

// MARK: - Errors

enum TranslationError: LocalizedError {
    case quotaExceeded
    case unauthorized
    case server(status: Int, detail: String?)
    case decoding(Error)
    case network(Error)
    case notHTTP

    var errorDescription: String? {
        switch self {
        case .quotaExceeded:
            return "Translation quota exceeded — you've used up your DeepL character credit."
        case .unauthorized:
            return "The server rejected the DeepL key. Check the DEEPL_AUTH_KEY on the backend."
        case .server(let status, let detail):
            return "Server error (\(status)): \(detail ?? "unknown")."
        case .decoding(let error):
            return "Couldn't read the server's response: \(error.localizedDescription)"
        case .network(let error):
            return "Network problem: \(error.localizedDescription)"
        case .notHTTP:
            return "Unexpected (non-HTTP) response from the server."
        }
    }
}
