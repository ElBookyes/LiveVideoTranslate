//
//  SearchVideosScreen.swift
//  LiveVideoTranslate
//
//  Created by Yordan Tuparov on 31.05.26.
//

import SwiftUI

private struct SearchFilter: Identifiable {
    let id: String
    let label: String
    let options: [String]

    static let all: [SearchFilter] = [
        .init(id: "language", label: "Language", options: ["Any", "English", "Bulgarian", "Spanish", "German"]),
        .init(id: "length",   label: "Length",   options: ["Any", "Under 4 min", "4–20 min", "Over 20 min"]),
        .init(id: "source",   label: "Source",   options: ["YouTube", "TikTok", "Vimeo", "My uploads"]),
    ]
}

struct SearchVideosScreen: View {
    @EnvironmentObject private var appState: AppState
    @StateObject private var vm = SearchVideosViewModel()
    @FocusState private var focused: Bool

    @State private var filterIndices: [String: Int] = [:]

    var body: some View {
        VStack(spacing: 0) {
            header
            content
        }
        .background(Theme.appBg.ignoresSafeArea())
        .keyboardDoneButton()
        .onAppear {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) { focused = true }
        }
    }

    // MARK: Header (search field + filters)

    private var header: some View {
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                HStack(spacing: 10) {
                    Image(systemName: "magnifyingglass")
                        .font(.system(size: 19, weight: .semibold))
                        .foregroundColor(Theme.accent)
                    TextField("", text: $vm.query, prompt: Text("Search videos").foregroundColor(Theme.faint))
                        .focused($focused)
                        .font(Theme.sans(16.5))
                        .foregroundColor(Theme.text)
                        .tint(Theme.accent)
                        .submitLabel(.search)
                        .autocorrectionDisabled()
                        .onChange(of: vm.query) { _ in vm.queryChanged() }
                        .onSubmit { commit(vm.trimmedQuery); vm.runSearchNow() }
                    if !vm.query.isEmpty {
                        Button { vm.query = ""; vm.queryChanged() } label: {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundColor(Theme.faint)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 13)
                .frame(height: 46)
                .background(Theme.card)
                .clipShape(Capsule())
                .overlay(Capsule().strokeBorder(Theme.accent, lineWidth: 1))

                Button("Cancel") { appState.presentingSearch = false }
                    .font(Theme.sans(16, .semibold))
                    .foregroundColor(Theme.accent)
                    .buttonStyle(.plain)
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)

            // filter buttons
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    Image(systemName: "slider.horizontal.3")
                        .font(.system(size: 17))
                        .foregroundColor(Theme.faint)
                    ForEach(SearchFilter.all) { filter in
                        filterChip(filter)
                    }
                }
                .padding(.horizontal, 16)
            }
            .padding(.top, 13)
            .padding(.bottom, 12)
        }
    }

    private func filterChip(_ filter: SearchFilter) -> some View {
        let idx = filterIndices[filter.id] ?? 0
        let value = filter.options[idx]
        let isDefault = idx == 0
        return Button {
            filterIndices[filter.id] = (idx + 1) % filter.options.count
        } label: {
            HStack(spacing: 6) {
                Text(filter.label)
                    .foregroundColor(isDefault ? Theme.faint : Theme.accent)
                if !isDefault {
                    Text(value).foregroundColor(Theme.text)
                }
                Image(systemName: "chevron.down")
                    .font(.system(size: 10, weight: .semibold))
                    .opacity(0.6)
            }
            .font(Theme.sans(13, .semibold))
            .foregroundColor(isDefault ? Theme.sub : Theme.text)
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(isDefault ? Theme.card : Theme.accentSoft)
            .clipShape(Capsule())
            .overlay(Capsule().strokeBorder(isDefault ? Theme.cardBorder : Theme.accent, lineWidth: 1))
        }
        .buttonStyle(.plain)
    }

    // MARK: Body

    @ViewBuilder
    private var content: some View {
        if vm.trimmedQuery.isEmpty {
            recentsList
        } else {
            resultsList
        }
    }

    private var recentsList: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 0) {
                HStack {
                    Text("Recent searches")
                        .font(Theme.sans(12.5, .semibold))
                        .foregroundColor(Theme.sub)
                    Spacer()
                    if !appState.recentSearches.isEmpty {
                        Button {
                            appState.clearRecentSearches()
                        } label: {
                            HStack(spacing: 5) {
                                Image(systemName: "trash")
                                Text("Clear")
                            }
                            .font(Theme.sans(13))
                            .foregroundColor(Theme.faint)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 8)

                if appState.recentSearches.isEmpty {
                    Text("No recent searches")
                        .font(Theme.sans(14))
                        .foregroundColor(Theme.ghost)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 20)
                        .padding(.vertical, 10)
                }

                ForEach(appState.recentSearches, id: \.self) { term in
                    HStack(spacing: 13) {
                        Image(systemName: "clock")
                            .font(.system(size: 17))
                            .foregroundColor(Theme.faint)
                        Button {
                            vm.query = term
                            vm.runSearchNow()
                        } label: {
                            Text(term)
                                .font(Theme.sans(15.5))
                                .foregroundColor(Theme.text)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                        .buttonStyle(.plain)
                        Button {
                            appState.removeRecentSearch(term)
                        } label: {
                            Image(systemName: "xmark")
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundColor(Theme.ghost)
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.horizontal, 20)
                    .padding(.vertical, 11)
                }
            }
            .padding(.top, 6)
        }
    }

    private var resultsList: some View {
        ScrollView(showsIndicators: false) {
            LazyVStack(spacing: 0) {
                if vm.isLoading && vm.results.isEmpty {
                    ProgressView()
                        .tint(Theme.accent)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 40)
                } else if let message = vm.errorMessage, vm.results.isEmpty {
                    Text(message)
                        .font(Theme.sans(14))
                        .foregroundColor(Theme.faint)
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: .infinity)
                        .padding(.horizontal, 24)
                        .padding(.vertical, 40)
                } else {
                    ForEach(vm.results) { video in
                        ResultRow(video: video) {
                            commit(vm.trimmedQuery)
                            appState.pick(video: video)
                        }
                    }
                    .padding(.horizontal, 16)
                }
            }
            .padding(.top, 4)
            .padding(.bottom, 24)
        }
    }

    private func commit(_ term: String) {
        appState.addRecentSearch(term)
    }
}
