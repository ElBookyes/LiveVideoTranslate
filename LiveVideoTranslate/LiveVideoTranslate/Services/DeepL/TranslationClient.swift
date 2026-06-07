//
//  TranslationClient.swift
//  LiveVideoTranslate
//
//  Created by Yordan Tuparov on 6.06.26.
//

import Foundation
import SwiftUI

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

// MARK: - Client

struct TranslationClient {
    let baseURL: URL
    private let session: URLSession

    init?(baseURLString: String, session: URLSession = .shared) {
        guard let url = URL(string: baseURLString) else { return nil }
        self.baseURL = url
        self.session = session
    }

    private var encoder: JSONEncoder {
        let e = JSONEncoder()
        e.keyEncodingStrategy = .convertToSnakeCase
        return e
    }

    private var decoder: JSONDecoder {
        let d = JSONDecoder()
        d.keyDecodingStrategy = .convertFromSnakeCase
        return d
    }

    /// Translate `text` into `targetLang`. Leave `sourceLang` nil to auto-detect.
    func translate(_ text: String,
                   to targetLang: String,
                   from sourceLang: String? = nil) async throws -> TranslateResponse {

        var request = URLRequest(url: baseURL.appendingPathComponent("translate"))
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(AppSecrets.apiSecret, forHTTPHeaderField: "X-API-Key")
        request.httpBody = try encoder.encode(
            TranslateRequest(text: text, targetLang: targetLang, sourceLang: sourceLang)
        )

        let data: Data, response: URLResponse
        do {
            (data, response) = try await session.data(for: request)
        } catch {
            throw TranslationError.network(error)
        }

        guard let http = response as? HTTPURLResponse else { throw TranslationError.notHTTP }

        switch http.statusCode {
        case 200:
            do { return try decoder.decode(TranslateResponse.self, from: data) }
            catch { throw TranslationError.decoding(error) }
        case 401:
            throw TranslationError.unauthorized
        case 429:
            throw TranslationError.quotaExceeded
        default:
            throw TranslationError.server(status: http.statusCode,
                                          detail: String(data: data, encoding: .utf8))
        }
    }

    /// Check how much of your DeepL character credit is left.
    func usage() async throws -> UsageResponse {
        let (data, response) = try await session.data(from: baseURL.appendingPathComponent("usage"))
        guard let http = response as? HTTPURLResponse else { throw TranslationError.notHTTP }
        guard http.statusCode == 200 else {
            throw TranslationError.server(status: http.statusCode,
                                          detail: String(data: data, encoding: .utf8))
        }
        do { return try decoder.decode(UsageResponse.self, from: data) }
        catch { throw TranslationError.decoding(error) }
    }
}


struct TranslateDemoView: View {
    private let client = TranslationClient(
        baseURLString: "https://python-translate-production.up.railway.app"
    )!

    @State private var input = "Ado is the best singer in the world"
    @State private var output = ""
    @State private var isLoading = false
    @State private var errorMessage: String?

    var body: some View {
        VStack(spacing: 16) {
            TextField("Text to translate", text: $input)
                .textFieldStyle(.roundedBorder)

            Button("Translate to German") {
                Task { await runTranslation() }
            }
            .disabled(isLoading || input.isEmpty)

            if isLoading { ProgressView() }
            if !output.isEmpty {
                Text(output).font(.title3).bold()
            }
            if let errorMessage {
                Text(errorMessage).foregroundStyle(.red).font(.caption)
            }
        }
        .padding()
    }

    @MainActor
    private func runTranslation() async {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }
        do {
            let result = try await client.translate(input, to: "JA")
            output = result.translatedText
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
