//
//  HomeView.swift
//  LiveVideoTranslate
//
//  Created by Yordan Tuparov on 31.05.26.
//

import SwiftUI

struct HomeView: View {
    @StateObject private var appState = AppState()
    @StateObject private var vm = WhisperViewModel()
    @StateObject private var broadcast = BroadcastController()

    var body: some View {
        ZStack(alignment: .bottom) {
            SpotlightBackground().ignoresSafeArea()

            Group {
                switch appState.selectedTab {
                case .video: VideoPage()
                case .voice: VoicePage()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            PillTabBar(active: $appState.selectedTab)
        }
        .environmentObject(appState)
        .environmentObject(vm)
        .environmentObject(broadcast)
        .preferredColorScheme(.dark)
        .fullScreenCover(isPresented: $appState.presentingSearch) {
            SearchVideosScreen()
                .environmentObject(appState)
                .preferredColorScheme(.dark)
        }
        .fullScreenCover(isPresented: $appState.presentingLanguage) {
            LanguageScreen(source: appState.sourceLanguage, target: appState.targetLanguage)
                .environmentObject(appState)
                .preferredColorScheme(.dark)
        }
//        .task {
//            await vm.showUsage()
//        }
    }
}
