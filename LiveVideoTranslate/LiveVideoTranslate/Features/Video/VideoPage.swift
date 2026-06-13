//
//  VideoPage.swift
//  LiveVideoTranslate
//
//  Created by Yordan Tuparov on 31.05.26.
//

import SwiftUI

struct VideoPage: View {
    @EnvironmentObject private var appState: AppState
    @EnvironmentObject private var vm: WhisperViewModel
    @EnvironmentObject private var broadcast: BroadcastController

    @StateObject private var suggestions = SearchVideosViewModel()
    @State private var selectedCategory = ""
    // True between tapping "Start translating" and the extension reporting it's live.
    @State private var pendingStart = false
    @State private var isVideoFullscreen = false

    private var video: YouTubeVideo? { appState.selectedVideo }
    private var translating: Bool { vm.isBroadcastTranscribing }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 0) {
                header
                    .padding(.horizontal, 20)
                    .padding(.bottom, 16)

                SearchBarButton { appState.presentingSearch = true }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 22)

                Group {
                    if let video {
                        YouTubePlayerContainer(videoID: video.id) { fullscreen in
                            isVideoFullscreen = fullscreen
                        }
                        .id(video.id)
                    } else {
                        VideoEmptyState { appState.presentingSearch = true }
                    }
                }
                .padding(.horizontal, 20)

                if let video {
                    loadedVideoSection(video)
                        .padding(.horizontal, 20)
                        .padding(.top, 14)
                }

                browseSection
                    .padding(.top, 28)

                suggestedSection
                    .padding(.top, 24)
            }
            .padding(.top, 8)
            .padding(.bottom, 120)
        }
        .background(
            BroadcastPickerHost(controller: broadcast)
                .frame(width: 0, height: 0)
                .allowsHitTesting(false)
        )
        // Start the poll loop only once the extension reports it's live (fresh file ready).
        .onReceive(NotificationCenter.default.publisher(for: .broadcastDidStart)) { _ in
            guard pendingStart else { return }
            pendingStart = false
            if !vm.isBroadcastTranscribing { vm.toggleBroadcastTranscription() }
        }
        // If the user ends the broadcast (Control Center / status bar), stop the loop.
        .onReceive(NotificationCenter.default.publisher(for: .broadcastDidFinish)) { _ in
            pendingStart = false
            if vm.isBroadcastTranscribing { vm.toggleBroadcastTranscription() }
        }
        .onAppear {
            vm.setSourceLanguage(appState.sourceLanguage.whisperCode)
            vm.setTargetLanguage(appState.targetLanguage.deepLTargetCode)
        }
        .onChange(of: appState.sourceLanguage) { vm.setSourceLanguage($0.whisperCode) }
        .onChange(of: appState.targetLanguage) { vm.setTargetLanguage($0.deepLTargetCode) }
        .fullscreenCaptions(isActive: isVideoFullscreen && translating, vm: vm)
    }

    // MARK: Header

    private var header: some View {
        HStack(alignment: .bottom) {
            VStack(alignment: .leading, spacing: 6) {
                MonoEyebrow(text: "Translate")
                Text("Video")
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

    // MARK: Loaded video (meta + start/caption)

    private func loadedVideoSection(_ video: YouTubeVideo) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 6) {
                Text(video.channelTitle)
                    .font(Theme.sans(13))
                    .foregroundColor(Theme.sub)
                if video.verified { VerifiedTick() }
            }
            Text(video.title)
                .font(Theme.sans(18, .bold))
                .foregroundColor(Theme.text)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 3)
            if !video.viewCountText.isEmpty || !video.ageText.isEmpty {
                Text([video.viewCountText, video.ageText].filter { !$0.isEmpty }.joined(separator: " · "))
                    .font(Theme.sans(12.5))
                    .foregroundColor(Theme.faint)
                    .padding(.top, 4)
            }

            if translating {
                CaptionBox(lines: vm.lines,
                           source: appState.sourceLanguage.code,
                           target: appState.targetLanguage.code)
                    .padding(.top, 16)
                Text("Playing the video feeds its audio to live transcription. End the broadcast from Control Center or the red status bar.")
                    .font(Theme.sans(11.5))
                    .foregroundColor(Theme.ghost)
                    .padding(.top, 8)
                Button {
                    vm.toggleBroadcastTranscription()
                } label: {
                    Text("Stop translating")
                        .font(Theme.sans(14.5, .semibold))
                        .foregroundColor(Theme.accent)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .overlay(Capsule().strokeBorder(Theme.cardBorder, lineWidth: 1))
                }
                .buttonStyle(.plain)
                .padding(.top, 10)
            } else if pendingStart {
                Button(action: cancelPendingStart) {
                    HStack(spacing: 9) {
                        ProgressView().tint(.white)
                        Text("Waiting for broadcast… Tap to cancel")
                    }
                    .font(Theme.sans(15.5, .semibold))
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: 54)
                    .background(Theme.accent.opacity(0.5))
                    .clipShape(Capsule())
                }
                .buttonStyle(.plain)
                .padding(.top, 16)
            } else {
                Button(action: startTranslating) {
                    HStack(spacing: 9) {
                        Text("Start translating")
                    }
                    .font(Theme.sans(16.5, .bold))
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: 54)
                    .background(Theme.accent)
                    .clipShape(Capsule())
                    .shadow(color: Theme.accent.opacity(0.4), radius: 14, y: 8)
                }
                .buttonStyle(.plain)
                .padding(.top, 16)
            }
        }
    }

    private func startTranslating() {
        // Present the system broadcast sheet.
        // The poll loop starts after the extension posts `.broadcastDidStart`
        pendingStart = true
        broadcast.presentPicker()
    }

    private func cancelPendingStart() {
        pendingStart = false
    }

    // MARK: Browse

    private var browseSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionLabel(text: "Browse categories")
            CategoryButtons(selected: $selectedCategory)
        }
        .onChange(of: selectedCategory) { id in
            guard let category = VideoCategory.all.first(where: { $0.id == id }) else { return }
            suggestions.query = category.label
            suggestions.runSearchNow()
        }
    }

    // MARK: Suggested

    private var suggestedSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionLabel(text: "Suggested to translate")

            if suggestions.isLoading && suggestions.results.isEmpty {
                ProgressView().tint(Theme.accent)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 24)
            } else if suggestions.results.isEmpty {
                Text("Tap a category above to see videos to translate.")
                    .font(Theme.sans(14))
                    .foregroundColor(Theme.ghost)
                    .padding(.horizontal, 20)
            } else {
                VStack(spacing: 0) {
                    ForEach(suggestions.results) { video in
                        ResultRow(video: video) { appState.pick(video: video) }
                    }
                }
                .padding(.horizontal, 20)
            }
        }
    }
}
