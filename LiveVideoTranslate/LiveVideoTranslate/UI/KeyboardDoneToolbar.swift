//
//  KeyboardDoneToolbar.swift
//  LiveVideoTranslate
//
//  Created by Yordan Tuparov on 31.05.26.
//

import SwiftUI
import Combine

struct KeyboardDoneToolbar: ViewModifier {
    @StateObject private var keyboard = KeyboardObserver()
    var title: String = "Done"

    func body(content: Content) -> some View {
        content.safeAreaInset(edge: .bottom, spacing: 0) {
            if keyboard.isVisible {
                doneBar
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(.easeOut(duration: 0.22), value: keyboard.isVisible)
    }

    private var doneBar: some View {
        HStack(spacing: 0) {
            Spacer()
            Button(title) { KeyboardDismiss.now() }
                .font(Theme.sans(16, .semibold))
                .foregroundColor(Theme.accent)
        }
        .padding(.horizontal, 16)
        .frame(height: 44)
        .frame(maxWidth: .infinity)
        .background(.ultraThinMaterial)
        .overlay(alignment: .top) { Hairline() }
    }
}

extension View {
    func keyboardDoneButton(title: String = "Done") -> some View {
        modifier(KeyboardDoneToolbar(title: title))
    }
}

enum KeyboardDismiss {
    static func now() {
        UIApplication.shared.sendAction(
            #selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil
        )
    }
}

@MainActor
final class KeyboardObserver: ObservableObject {
    @Published var isVisible = false
    private var tokens: [NSObjectProtocol] = []

    init() {
        let nc = NotificationCenter.default
        tokens.append(nc.addObserver(forName: UIResponder.keyboardWillShowNotification,
                                     object: nil, queue: .main) { [weak self] _ in
            self?.isVisible = true
        })
        tokens.append(nc.addObserver(forName: UIResponder.keyboardWillHideNotification,
                                     object: nil, queue: .main) { [weak self] _ in
            self?.isVisible = false
        })
    }

    deinit {
        tokens.forEach { NotificationCenter.default.removeObserver($0) }
    }
}
