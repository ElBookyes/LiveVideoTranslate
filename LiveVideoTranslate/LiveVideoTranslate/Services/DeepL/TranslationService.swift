//
//  TranslationService.swift
//  LiveVideoTranslate
//
//  Created by Yordan Tuparov on 7.06.26.
//

import Foundation

struct TranslationService {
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
        request.setValue(APIConstants.apiSecret, forHTTPHeaderField: "X-API-Key")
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
