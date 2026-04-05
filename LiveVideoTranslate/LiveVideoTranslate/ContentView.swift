//
//  ContentView.swift
//  LiveVideoTranslate
//
//  Created by Yordan Tuparov on 15.02.26.
//

import Foundation
import SwiftUI
import ReplayKit
import Combine
import YouTubePlayerKit

struct ContentView: View {
    @StateObject private var vm = WhisperViewModel()
    @StateObject private var recorder = BroadcastRecorder()

    var body: some View {
        VStack(spacing: 20) {
            ScrollView {
                Text(vm.resultText)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding()
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color(.systemGray6))
            .cornerRadius(12)
            
//            Button(recorder.isRecording ? "Stop Recording" : "Start Recording") {
//                if recorder.isRecording {
//                    recorder.stopRecording()
//                } else {
//                    recorder.startRecording()
//                }
//                testWebHook()
//            }
//            .buttonStyle(.borderedProminent)
//            .tint(recorder.isRecording ? .red : .blue)
            
            YouTubePlayerView(
                "https://www.youtube.com/watch?v=aV4j5pXLP-I"
            )
            .frame(height: 220)
            
            BroadcastPickerView()
                .frame(width: 60, height: 60)

            HStack(spacing: 16) {
                Button(vm.isCapturing ? "Stop" : "Record") {
                    vm.toggleCapture()
                }
                .buttonStyle(.borderedProminent)
                .tint(vm.isCapturing ? .red : .blue)

                Button("Transcribe") {
                    vm.transcribe()
                }
                .buttonStyle(.borderedProminent)
                .disabled(vm.isCapturing)

                Button("Realtime") {
                    vm.toggleRealtime()
                }
                .buttonStyle(.borderedProminent)
                .tint(vm.isRealtime ? .green : .gray)
            }
            
            Button(vm.isBroadcastTranscribing ? "Stop Broadcast Transcription" : "Broadcast Transcribe") {
                vm.toggleBroadcastTranscription()
            }
            .buttonStyle(.borderedProminent)
            .tint(vm.isBroadcastTranscribing ? .red : .orange)
            .padding(.bottom)
        }
        .padding()
    }
    
    private func testWebHook() {
        let url = URL(string: "https://webhook.site/f6c912aa-de4a-4478-b34e-d7029edce550")!
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.httpBody = "Hello from iOS!".data(using: .utf8)
        
        URLSession.shared.dataTask(with: request) { data, response, error in
            if let error = error {
                print("Error: \(error)")
            } else {
                print("Success!")
            }
        }.resume()
    }
}

final class BroadcastRecorder: ObservableObject {
    @Published var isRecording = false
    @Published var statusMessage: String?
    @Published var error: String?
    
    private let picker = RPSystemBroadcastPickerView()
    
    init() {
        picker.preferredExtension = "LVT.LiveVideoTranslate.audioFlow"
        picker.showsMicrophoneButton = false
    }
    
    func startRecording() {
        print("STARTED RECORDING")
        // Trigger the system broadcast picker
        // This will show the iOS system UI to start broadcast
        for view in picker.subviews {
            if let button = view as? UIButton {
                button.sendActions(for: .touchUpInside)
            }
        }
    }
    
    func stopRecording() {
        // Broadcast is controlled by the extension
        // Stopping happens through control center or the red status bar
        statusMessage = "Stop recording from Control Center or status bar"
    }
}

struct BroadcastPickerView: UIViewRepresentable {
    func makeUIView(context: Context) -> RPSystemBroadcastPickerView {
        let picker = RPSystemBroadcastPickerView(frame: CGRect(x: 0, y: 0, width: 60, height: 60))
        picker.preferredExtension = "LVT.LiveVideoTranslate.audioFlow"
        picker.showsMicrophoneButton = false
        return picker
    }
    func updateUIView(_ uiView: RPSystemBroadcastPickerView, context: Context) {}
}
