//
//  ContentView.swift
//  LiveVideoTranslate
//
//  Created by Yordan Tuparov on 15.02.26.
//

import SwiftUI

struct ContentView: View {
    @StateObject private var whisper = WhisperState()

    var body: some View {
        VStack(spacing: 20) {

            // Result area
            ScrollView {
                Text(whisper.resultText)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding()
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color(.systemGray6))
            .cornerRadius(12)

            // Error
            if let error = whisper.errorMessage {
                Text(error)
                    .foregroundColor(.red)
                    .font(.caption)
            }

            // Controls
            HStack(spacing: 16) {
                Button(whisper.isCapturing ? "Stop" : "Record") {
                    whisper.toggleCapture()
                }
                .buttonStyle(.borderedProminent)
                .tint(whisper.isCapturing ? .red : .blue)

                Button("Transcribe") {
                    whisper.transcribe()
                }
                .buttonStyle(.borderedProminent)
                .disabled(whisper.isCapturing)

                Button("Realtime") {
                    whisper.toggleRealtime()
                }
                .buttonStyle(.borderedProminent)
                .tint(whisper.isRealtime ? .green : .gray)
            }
            .padding(.bottom)
        }
        .padding()
    }
}

