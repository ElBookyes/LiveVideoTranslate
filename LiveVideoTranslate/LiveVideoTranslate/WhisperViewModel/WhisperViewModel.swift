//
//  WhisperViewModel.swift
//  LiveVideoTranslate
//
//  Created by Yordan Tuparov on 8.03.26.
//

import Foundation
import Combine

@MainActor
class WhisperViewModel: ObservableObject {
    @Published var resultText = "Press Record to start"
    @Published var isCapturing = false
    @Published var isRealtime = false

    private let bridge: WhisperImplement

    init() {
        bridge = WhisperImplement()
        bridge.onTranscription = { [weak self] result in
            self?.resultText = result
        }
        bridge.onStatusChange = { [weak self] capturing in
            self?.isCapturing = capturing
        }
    }

    func toggleCapture() {
        isCapturing ? bridge.stopCapturing() : bridge.startCapturing()
    }

    func transcribe() {
        bridge.transcribe()
    }

    func toggleRealtime() {
        isRealtime.toggle()
        bridge.isRealtime = isRealtime
    }
}
