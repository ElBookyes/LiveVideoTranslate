//
//  LanguageScreen.swift
//  LiveVideoTranslate
//
//  Created by Yordan Tuparov on 31.05.26.
//

import SwiftUI

struct LanguageScreen: View {
    @EnvironmentObject private var appState: AppState

    private enum Field { case source, target }

    @State private var field: Field = .source
    @State private var src: Language
    @State private var tgt: Language
    @State private var query = ""

    init(source: Language, target: Language) {
        _src = State(initialValue: source)
        _tgt = State(initialValue: target)
    }

    private var filtered: [Language] {
        let q = query.trimmingCharacters(in: .whitespaces).lowercased()
        guard !q.isEmpty else { return Language.all }
        return Language.all.filter {
            ($0.name + " " + $0.native + " " + $0.code).lowercased().contains(q)
        }
    }

    private var current: Language { field == .source ? src : tgt }

    var body: some View {
        VStack(spacing: 0) {
            header
            languageList
            applyBar
        }
        .background(Theme.appBg.ignoresSafeArea())
        .keyboardDoneButton()
    }

    private var header: some View {
        VStack(spacing: 14) {
            HStack {
                Text("Languages")
                    .font(Theme.sans(26, .bold))
                    .foregroundColor(Theme.text)
                Spacer()
                Button {
                    appState.presentingLanguage = false
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundColor(Theme.text)
                        .frame(width: 34, height: 34)
                        .background(Theme.card)
                        .clipShape(Circle())
                        .overlay(Circle().strokeBorder(Theme.cardBorder, lineWidth: 1))
                }
                .buttonStyle(.plain)
            }

            HStack(spacing: 8) {
                fieldCard(role: .source, language: src, label: "Translate from")
                Button { swap() } label: {
                    Image(systemName: "arrow.left.arrow.right")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundColor(Theme.accent)
                        .frame(width: 42, height: 42)
                        .background(Theme.card)
                        .clipShape(Circle())
                        .overlay(Circle().strokeBorder(Theme.cardBorder, lineWidth: 1))
                }
                .buttonStyle(.plain)
                fieldCard(role: .target, language: tgt, label: "Translate to")
            }

            // search
            HStack(spacing: 10) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundColor(Theme.faint)
                TextField("", text: $query,
                          prompt: Text("Search language to set \(field == .source ? "source" : "target")")
                            .foregroundColor(Theme.faint))
                    .font(Theme.sans(15.5))
                    .foregroundColor(Theme.text)
                    .tint(Theme.accent)
                    .autocorrectionDisabled()
                if !query.isEmpty {
                    Button { query = "" } label: {
                        Image(systemName: "xmark.circle.fill").foregroundColor(Theme.faint)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 13)
            .frame(height: 44)
            .cardStyle(radius: Theme.buttonRadius)
        }
        .padding(.horizontal, 20)
        .padding(.top, 8)
        .padding(.bottom, 12)
    }

    private func fieldCard(role: Field, language: Language, label: String) -> some View {
        let on = field == role
        return Button {
            field = role
            query = ""
        } label: {
            VStack(alignment: .leading, spacing: 7) {
                Text(label.uppercased())
                    .font(Theme.mono(9.5))
                    .tracking(1.5)
                    .foregroundColor(on ? Theme.accent : Theme.faint)
                HStack(spacing: 9) {
                    Text(language.flag).font(.system(size: 21))
                    Text(language.name)
                        .font(Theme.sans(17, .bold))
                        .foregroundColor(Theme.text)
                        .lineLimit(1)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .background(on ? Theme.accentSoft : Theme.card)
            .clipShape(RoundedRectangle(cornerRadius: Theme.radius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: Theme.radius, style: .continuous)
                    .strokeBorder(on ? Theme.accent : Theme.cardBorder, lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }

    private var languageList: some View {
        ScrollView(showsIndicators: false) {
            LazyVStack(spacing: 0) {
                Text("Choose \(field == .source ? "source" : "target") language".uppercased())
                    .font(Theme.sans(11.5, .semibold))
                    .tracking(1.2)
                    .foregroundColor(Theme.faint)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 8)

                ForEach(filtered) { lang in
                    languageRow(lang)
                }

                if filtered.isEmpty {
                    Text("No languages match “\(query)”.")
                        .font(Theme.sans(14))
                        .foregroundColor(Theme.ghost)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(20)
                }
            }
            .padding(.bottom, 16)
        }
    }

    private func languageRow(_ lang: Language) -> some View {
        let selected = lang.code == current.code
        let otherCode = field == .source ? tgt.code : src.code
        let isOther = lang.code == otherCode
        return Button {
            pick(lang)
        } label: {
            HStack(spacing: 13) {
                Text(lang.flag).font(.system(size: 23)).frame(width: 26)
                VStack(alignment: .leading, spacing: 1) {
                    Text(lang.name)
                        .font(Theme.sans(16, .semibold))
                        .foregroundColor(Theme.text)
                    Text(lang.native + (isOther ? " · current \(field == .source ? "target" : "source")" : ""))
                        .font(Theme.sans(13))
                        .foregroundColor(Theme.faint)
                }
                Spacer()
                Text(lang.code)
                    .font(Theme.mono(11))
                    .foregroundColor(Theme.ghost)
                if selected {
                    Image(systemName: "checkmark")
                        .font(.system(size: 17, weight: .bold))
                        .foregroundColor(Theme.accent)
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
            .background(selected ? Theme.accentSoft : Color.clear)
            .overlay(alignment: .leading) {
                if selected { Rectangle().fill(Theme.accent).frame(width: 2) }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private var applyBar: some View {
        VStack(spacing: 0) {
            Hairline()
            Button {
                appState.applyLanguages(source: src, target: tgt)
            } label: {
                HStack(spacing: 9) {
                    Image(systemName: "globe")
                    Text("Use \(src.name) → \(tgt.name)")
                }
                .font(Theme.sans(16.5, .bold))
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .frame(height: 52)
                .background(Theme.accent)
                .clipShape(Capsule())
            }
            .buttonStyle(.plain)
            .padding(.horizontal, 20)
            .padding(.top, 12)
            .padding(.bottom, 30)
        }
    }

    // MARK: Logic (mirrors the design: avoid same language on both sides)

    private func pick(_ lang: Language) {
        if field == .source {
            if lang.code == tgt.code { tgt = src }   // swap to avoid duplicate
            src = lang
            field = .target
            query = ""
        } else {
            if lang.code == src.code { src = tgt }
            tgt = lang
        }
    }

    private func swap() {
        let s = src; src = tgt; tgt = s
    }
}
