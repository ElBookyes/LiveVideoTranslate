//
//  ContentView.swift
//  LiveVideoTranslate
//
//  Created by Yordan Tuparov on 15.02.26.
//

import SwiftUI

struct ContentView: View {
    @StateObject private var vm = WhisperViewModel()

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
            .padding(.bottom)
        }
        .padding()
    }
}

