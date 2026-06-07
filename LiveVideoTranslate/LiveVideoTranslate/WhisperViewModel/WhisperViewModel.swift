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
    let text: String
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
    }

    // MARK: - Transcript lines

    func clearTranscript() {
        lines = []
        resultText = ""
    }

    // Split the rolling transcription into sentences
    private func updateLines(from text: String) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { lines = []; return }

        var pieces: [String] = []
        var current = ""
        for ch in trimmed {
            current.append(ch)
            if ".!?".contains(ch) {
                let piece = current.trimmingCharacters(in: .whitespaces)
                if !piece.isEmpty { pieces.append(piece) }
                current = ""
            }
        }
        let tail = current.trimmingCharacters(in: .whitespaces)
        if !tail.isEmpty { pieces.append(tail) }
        if pieces.isEmpty { pieces = [trimmed] }

        let lastIndex = pieces.count - 1
        lines = pieces.enumerated().map { idx, piece in
            TranscriptLine(id: idx, text: piece, isLive: idx == lastIndex)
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
        bridge.isRealtime = false
        isRealtime = false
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
}
