//
//  WhisperState.swift
//  LiveVideoTranslate
//
//  Created by Yordan Tuparov on 8.03.26.
//

import Foundation
@preconcurrency import AVFoundation
import Combine

@MainActor
class WhisperState: ObservableObject {

    @Published var isCapturing = false
    @Published var isRealtime = false
    @Published var resultText = "Press Record to start"
    @Published var errorMessage: String?

    private var audioEngine = AVAudioEngine()
    private var inputNode: AVAudioInputNode { audioEngine.inputNode }

    private var bridge: WhisperBridge?

    // Audio storage
    private var audioBuffer: [Float] = []
    private let maxAudioSeconds = 30
    private let sampleRate: Double = 16000

    // Realtime control
    private var realtimeTimer: Timer?
    private var isTranscribing = false
    private var lastTranscribedSampleCount = 0  // tracks where we left off

    init() {
        loadModel()
        setupAudioSession()
    }

    // MARK: - Setup

    private func loadModel() {
        guard let modelPath = Bundle.main.path(forResource: "ggml-base.en", ofType: "bin") else {
            errorMessage = "Model file not found"
            return
        }
        bridge = WhisperBridge(modelPath: modelPath)
    }

    private func setupAudioSession() {
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.record, mode: .measurement, options: .duckOthers)
            try session.setActive(true, options: .notifyOthersOnDeactivation)
        } catch {
            errorMessage = "Audio session error: \(error.localizedDescription)"
        }
    }

    // MARK: - Capture

    func toggleCapture() {
        isCapturing ? stopCapturing() : startCapturing()
    }

    private func startCapturing() {
        audioBuffer.removeAll()
        lastTranscribedSampleCount = 0

        guard let whisperFormat = AVAudioFormat(
            commonFormat: .pcmFormatFloat32,
            sampleRate: sampleRate,
            channels: 1,
            interleaved: false
        ) else { return }

        let inputFormat = inputNode.outputFormat(forBus: 0)

        inputNode.installTap(onBus: 0, bufferSize: 4096, format: inputFormat) { [weak self] buffer, _ in
            guard let self else { return }
            guard let converted = self.convert(buffer: buffer, to: whisperFormat) else { return }

            let frames = Int(converted.frameLength)
            guard let channelData = converted.floatChannelData?[0] else { return }
            let samples = Array(UnsafeBufferPointer(start: channelData, count: frames))

            // AVAudioEngine tap fires on a background thread — dispatch to MainActor
            Task { @MainActor in
                self.audioBuffer.append(contentsOf: samples)

                // Cap buffer
                let maxSamples = Int(self.sampleRate) * self.maxAudioSeconds
                if self.audioBuffer.count > maxSamples {
                    self.audioBuffer.removeFirst(self.audioBuffer.count - maxSamples)
                    self.lastTranscribedSampleCount = max(0, self.lastTranscribedSampleCount - (self.audioBuffer.count - maxSamples))
                }
            }
        }

        do {
            try audioEngine.start()
            isCapturing = true
        } catch {
            errorMessage = "Failed to start audio engine: \(error.localizedDescription)"
        }
    }

    func stopCapturing() {
        inputNode.removeTap(onBus: 0)
        audioEngine.stop()
        isCapturing = false
        stopRealtimeTimer()
    }

    // MARK: - Realtime Timer

    func toggleRealtime() {
        isRealtime.toggle()
        if isRealtime {
            startRealtimeTimer()
        } else {
            stopRealtimeTimer()
        }
    }

    private func startRealtimeTimer() {
        // Fire every 2 seconds — adjust to taste
        realtimeTimer = Timer.scheduledTimer(withTimeInterval: 2.0, repeats: true) { [weak self] _ in
            guard let strongSelf = self else { return }
            Task { @MainActor [strongSelf] in
                strongSelf.transcribeNewAudio()
            }
        }
    }

    private func stopRealtimeTimer() {
        realtimeTimer?.invalidate()
        realtimeTimer = nil
    }

    // MARK: - Transcription

    // Called manually for full buffer transcription
    func transcribe() {
        let samples = audioBuffer
        guard !samples.isEmpty else {
            resultText = "No audio recorded"
            return
        }
        runTranscription(on: samples, append: false)
    }

    // Called by realtime timer — only processes new audio
    private func transcribeNewAudio() {
        guard !isTranscribing else { return }  // skip if already busy

        let newSamples = Array(audioBuffer.suffix(from: lastTranscribedSampleCount))

        // Need at least 1 second of new audio to bother
        guard newSamples.count > Int(sampleRate) else { return }

        lastTranscribedSampleCount = audioBuffer.count
        runTranscription(on: newSamples, append: true)
    }

    private func runTranscription(on samples: [Float], append: Bool) {
        isTranscribing = true

        Task.detached(priority: .userInitiated) { [weak self] in
            guard let self else { return }

            var mutableSamples = samples
            let result = await self.bridge?.transcribeAudio(
                &mutableSamples,
                count: Int32(mutableSamples.count)
            ) ?? ""

            await MainActor.run {
                if !result.isEmpty {
                    if append {
                        self.resultText += result  // realtime: keep appending
                    } else {
                        self.resultText = result   // manual: replace
                    }
                }
                self.isTranscribing = false
            }
        }
    }

    // MARK: - Format Conversion

    private func convert(buffer: AVAudioPCMBuffer, to format: AVAudioFormat) -> AVAudioPCMBuffer? {
        guard let converter = AVAudioConverter(from: buffer.format, to: format) else { return nil }

        let ratio = format.sampleRate / buffer.format.sampleRate
        let outputFrames = AVAudioFrameCount(Double(buffer.frameLength) * ratio)

        guard let output = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: outputFrames) else { return nil }

        var error: NSError?
        var inputProvided = false

        converter.convert(to: output, error: &error) { _, outStatus in
            if inputProvided {
                outStatus.pointee = .noDataNow
                return nil
            }
            outStatus.pointee = .haveData
            inputProvided = true
            return buffer
        }

        return error == nil ? output : nil
    }
}

