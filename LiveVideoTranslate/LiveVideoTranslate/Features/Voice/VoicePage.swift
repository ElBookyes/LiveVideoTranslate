//
//  VoicePage.swift
//  LiveVideoTranslate
//
//  Created by Yordan Tuparov on 31.05.26.
//

import SwiftUI

struct VoicePage: View {
    @EnvironmentObject private var appState: AppState
    @EnvironmentObject private var vm: WhisperViewModel

    // True once the user has started a session (mic dropped to the dock).
    @State private var started = false

    private let dockHeight: CGFloat = 188

    private var listening: Bool { vm.isCapturing }

    var body: some View {
        VStack(spacing: 0) {
            header
                .padding(.horizontal, 20)
                .padding(.top, 8)
                .padding(.bottom, 14)

            GeometryReader { geo in
                ZStack(alignment: .top) {
                    transcript
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                        .padding(.bottom, dockHeight)
                        .opacity(started ? 1 : 0)

                    micDock
                        .frame(maxWidth: .infinity)
                        .position(
                            x: geo.size.width / 2,
                            y: started ? geo.size.height - dockHeight / 2 : geo.size.height / 2
                        )
                }
            }
        }
        .padding(.bottom, 90)   // clear the floating tab bar
        .onAppear {
            vm.setSourceLanguage(appState.sourceLanguage.whisperCode)
            vm.setTargetLanguage(appState.targetLanguage.deepLTargetCode)
        }
        .onChange(of: appState.sourceLanguage) { vm.setSourceLanguage($0.whisperCode) }
        .onChange(of: appState.targetLanguage) { vm.setTargetLanguage($0.deepLTargetCode) }
    }

    // MARK: Header

    private var header: some View {
        HStack(alignment: .bottom) {
            VStack(alignment: .leading, spacing: 6) {
                MonoEyebrow(text: "Translate")
                Text("Voice")
                    .font(Theme.sans(34, .bold))
                    .foregroundColor(Theme.text)
            }
            Spacer()
            LanguagePill(source: appState.sourceLanguage.code,
                         target: appState.targetLanguage.code) {
                appState.presentingLanguage = true
            }
        }
    }

    // MARK: Transcript

    private var transcript: some View {
        TranscriptStreamView(lines: vm.lines,
                             placeholder: "Listening…",
                             emphasized: true)
            .padding(.horizontal, 20)
            .mask(
                LinearGradient(colors: [.black, .clear],
                               startPoint: .init(x: 0.5, y: 0.94),
                               endPoint: .bottom)
            )
    }

    // MARK: Mic dock

    private var micDock: some View {
        VStack(spacing: 0) {
            if started {
                Waveform(active: listening)
                    .padding(.bottom, 12)
            }

            Button(action: toggle) {
                ZStack {
                    if listening || !started {
                        MicPulseRings()
                    }
                    Circle()
                        .fill(micFill)
                        .overlay(Circle().strokeBorder(Theme.hairline, lineWidth: started && !listening ? 1 : 0))
                        .shadow(color: (listening || !started) ? Theme.accent.opacity(0.45) : .clear,
                                radius: 22, y: 12)
                    Image(systemName: "mic.fill")
                        .font(.system(size: started ? 30 : 48, weight: .medium))
                        .foregroundColor(.white)
                }
                .frame(width: started ? 76 : 128, height: started ? 76 : 128)
            }
            .buttonStyle(.plain)

            label
                .padding(.top, started ? 11 : 26)
        }
        .padding(.horizontal, 20)
    }

    private var micFill: Color {
        if listening { return Theme.accent }
        return started ? Theme.card : Theme.accent
    }

    @ViewBuilder
    private var label: some View {
        if !started {
            VStack(spacing: 7) {
                Text("Tap to translate")
                    .font(Theme.sans(22, .bold))
                    .foregroundColor(Theme.text)
                Text("Speak and your words appear as live captions.")
                    .font(Theme.sans(14.5))
                    .foregroundColor(Theme.sub)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: 230)
            }
        } else {
            Text(listening ? "Listening — tap to stop" : "Paused — tap to resume")
                .font(Theme.sans(13, .semibold))
                .foregroundColor(listening ? Theme.accent : Theme.sub)
        }
    }

    // MARK: Actions

    private func toggle() {
        withAnimation(.timingCurve(0.5, 0.05, 0.2, 1, duration: 0.55)) {
            started = true
        }
        if !vm.isRealtime { vm.setRealtime(true) }
        vm.toggleCapture()   // start/pause mic capture; isCapturing reflects state
    }
}

/// Expanding pulse rings drawn behind the mic button.
private struct MicPulseRings: View {
    var color: Color = Theme.accent
    @State private var animate = false

    var body: some View {
        ZStack {
            ForEach(0..<2, id: \.self) { i in
                Circle()
                    .stroke(color, lineWidth: 2)
                    .scaleEffect(animate ? 1.65 : 1.0)
                    .opacity(animate ? 0 : 0.5)
                    .animation(
                        .easeOut(duration: 1.8)
                            .repeatForever(autoreverses: false)
                            .delay(Double(i) * 0.9),
                        value: animate
                    )
            }
        }
        .onAppear { animate = true }
    }
}
