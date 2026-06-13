//
//  WhisperViewModel.swift
//  LiveVideoTranslate
//
//  Created by Yordan Tuparov on 8.03.26.
//

import Foundation
import Combine

private let kMinSamplesBeforeTranscribe = 16000 * 2 // ~2 seconds at 16 kHz

// A single transcription line displayed by the UI (caption box / voice transcript).
struct TranscriptLine: Identifiable, Equatable {
    let id: Int
    let source: String
    var translation: String?
    let isLive: Bool
}

@MainActor
class WhisperViewModel: ObservableObject {
    @Published var resultText = "Press Record to start"
    @Published var isCapturing = false
    @Published var isRealtime = false
    @Published var isBroadcastTranscribing = false

    @Published var lines: [TranscriptLine] = []

    private let bridge: WhisperImplement
    private var broadcastTimer: Timer?
    private var broadcastReadOffset: Int = 0
    private var broadcastSamplesAccumulated: Int = 0

    private let translationService = TranslationService(
        baseURLString: APIConstants.baseURL
    )!
    private var translationCache: [String: String] = [:]
    private var lastTranslation: String?                    // keep showing until the next pass lands
    private var translateTask: Task<Void, Never>?
    private var translateScheduled = false
    private var deepLSource = "EN"
    private var deepLTarget = "BG"
    private let translationInterval: UInt64 = 500_000_000   // 0.5s throttle between passes

    private let translationEnabled = true

    init() {
        bridge = WhisperImplement()
        bridge.onTranscription = { [weak self] result in
            guard let strongSelf = self else { return }
            strongSelf.resultText = result
            strongSelf.updateLines(from: result)
        }
        bridge.onStatusChange = { [weak self] capturing in
            guard let strongSelf = self else { return }
            strongSelf.isCapturing = capturing
        }
    }

    // MARK: - Microphone capture (Voice tab)

    func toggleCapture() {
        if isCapturing {
            bridge.stopCapturing()
        } else {
            // Mutual exclusion: the mic and the broadcast feed share one bridge buffer.
            if isBroadcastTranscribing { stopBroadcastTranscription() }
            clearTranscript()
            bridge.resetBuffer()
            bridge.startCapturing()
        }
    }

    func transcribe() {
        bridge.transcribe()
    }

    func toggleRealtime() {
        isRealtime.toggle()
        bridge.isRealtime = isRealtime
    }

    func setRealtime(_ on: Bool) {
        isRealtime = on
        bridge.isRealtime = on
    }

    func setSourceLanguage(_ code: String) {
        bridge.languageCode = code
        deepLSource = code.uppercased()
        languagesChanged()
    }

    func setTargetLanguage(_ code: String) {
        deepLTarget = code
        languagesChanged()
    }

    // MARK: - Transcript lines

    func clearTranscript() {
        translateTask?.cancel()
        translateScheduled = false
        translationCache.removeAll()
        lastTranslation = nil
        lines = []
        resultText = ""
    }

    private func updateLines(from text: String) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { lines = []; return }

        lines = [TranscriptLine(id: 0, source: trimmed, translation: nil, isLive: true)]
        applyTranslations()
        scheduleTranslation()
    }

    // MARK: - Translation

    private func cacheKey(_ source: String) -> String { "\(deepLSource)>\(deepLTarget):\(source)" }

    private var sourceEqualsTarget: Bool {
        let targetBase = deepLTarget.split(separator: "-").first.map(String.init) ?? deepLTarget
        return deepLSource.uppercased() == targetBase.uppercased()
    }

    private func applyTranslations() {
        let passthrough = !translationEnabled || sourceEqualsTarget
        lines = lines.map { line in
            var l = line
            l.translation = passthrough ? line.source
                                        : (translationCache[cacheKey(line.source)] ?? lastTranslation)
            return l
        }
    }

    private func languagesChanged() {
        guard !lines.isEmpty else { return }
        applyTranslations()
        scheduleTranslation()
    }

    private func scheduleTranslation() {
        guard translationEnabled else { return }
        guard !translateScheduled else { return }
        translateScheduled = true
        translateTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: self?.translationInterval ?? 500_000_000)
            if !Task.isCancelled { await self?.translatePending() }
            self?.translateScheduled = false
        }
    }

    private func translatePending() async {
        guard !sourceEqualsTarget else { applyTranslations(); return }

        var seen = Set<String>()
        let needed = lines
            .map { $0.source }
            .filter { translationCache[cacheKey($0)] == nil && seen.insert($0).inserted }
        guard !needed.isEmpty else { return }

        for source in needed {
            if Task.isCancelled { return }
            do {
                let translated = try await translationService.translate(
                    source, to: deepLTarget, from: deepLSource
                ).translatedText
                if Task.isCancelled { return }
                translationCache[cacheKey(source)] = translated
                lastTranslation = translated
                applyTranslations()
            } catch {
                // Hard failures won't fix themselves on retry — stop the pass.
                if case TranslationError.unauthorized = error { return }
                if case TranslationError.quotaExceeded = error { return }
                // Otherwise leave this line on its source fallback and try the next.
            }
        }
    }

    // MARK: - Broadcast Transcription

    func toggleBroadcastTranscription() {
        isBroadcastTranscribing ? stopBroadcastTranscription() : startBroadcastTranscription()
    }

    private func startBroadcastTranscription() {
        guard let url = SharedData.sharedAudioFileURL else {
            resultText = "Error: cannot access shared container"
            return
        }

        // Mutual exclusion with the mic path (shared bridge buffer).
        if isCapturing { bridge.stopCapturing() }
        clearTranscript()

        bridge.resetBuffer()
        broadcastSamplesAccumulated = 0

        // Skip past any audio already in the file — only transcribe new audio
        if let attrs = try? FileManager.default.attributesOfItem(atPath: url.path),
           let fileSize = attrs[.size] as? Int {
            broadcastReadOffset = fileSize
            print("[Broadcast] Skipping \(fileSize) existing bytes, reading from offset \(fileSize)")
        } else {
            broadcastReadOffset = 0
            print("[Broadcast] No existing file, starting from offset 0")
        }

        isBroadcastTranscribing = true
        bridge.isRealtime = true
        isRealtime = true
        resultText = "Listening for broadcast audio…"

        broadcastTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.pollBroadcastAudio()
            }
        }
    }

    private func stopBroadcastTranscription() {
        isBroadcastTranscribing = false
        broadcastTimer?.invalidate()
        broadcastTimer = nil
        translateTask?.cancel()
        translateScheduled = false
        bridge.isRealtime = false
        isRealtime = false

        CFNotificationCenterPostNotification(
            CFNotificationCenterGetDarwinNotifyCenter(),
            CFNotificationName("LVT.broadcast.stopRequest" as CFString),
            nil, nil, true)
    }

    private func pollBroadcastAudio() {
        guard let url = SharedData.sharedAudioFileURL else {
            print("[Broadcast] No shared URL")
            return
        }

        let fileExists = FileManager.default.fileExists(atPath: url.path)
        let fileSize: Int
        if let attrs = try? FileManager.default.attributesOfItem(atPath: url.path),
           let size = attrs[.size] as? Int {
            fileSize = size
        } else {
            fileSize = 0
        }

        guard fileExists else {
            print("[Broadcast] File does not exist yet")
            return
        }

        guard fileSize > broadcastReadOffset else {
            print("[Broadcast] No new data (file: \(fileSize) bytes, offset: \(broadcastReadOffset))")
            return
        }

        guard let handle = try? FileHandle(forReadingFrom: url) else {
            print("[Broadcast] Cannot open file for reading")
            return
        }
        defer { try? handle.close() }

        handle.seek(toFileOffset: UInt64(broadcastReadOffset))
        let data = handle.readDataToEndOfFile()

        guard data.count > 0 else { return }

        broadcastReadOffset += data.count
        broadcastSamplesAccumulated += data.count / MemoryLayout<Int16>.size
        
        print("[Broadcast] Read \(data.count) bytes (\(data.count / 2) samples). Total accumulated: \(broadcastSamplesAccumulated)")

        bridge.feedPCMData(data)

        if broadcastSamplesAccumulated >= kMinSamplesBeforeTranscribe {
            bridge.transcribe()
        } else {
            print("[Broadcast] Accumulating audio… \(broadcastSamplesAccumulated)/\(kMinSamplesBeforeTranscribe) samples")
        }
    }
    
    func showUsage() async {
        do {
            let data = try await translationService.usage()
            print("CURRENT USAGE: \(data.characterCount)/\(data.characterLimit)")
        } catch {
            print("ERROR: FAILED TO FETCH USAGE")
        }
    }
}
