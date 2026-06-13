//
//  FullscreenCaptionOverlay.swift
//  LiveVideoTranslate
//
//  Created by Yordan Tuparov on 13.06.26.
//

import Foundation
import UIKit
import Combine
import SwiftUI

/// Set the fullscreen captions in their own window that is layered above everything.
extension View {
    func fullscreenCaptions(isActive: Bool, vm: WhisperViewModel) -> some View {
        modifier(CaptionOverlayModifier(isActive: isActive, vm: vm))
    }
}

private struct CaptionOverlayModifier: ViewModifier {
    let isActive: Bool
    let vm: WhisperViewModel

    @State private var controller = CaptionOverlayController()

    func body(content: Content) -> some View {
        content
            .onChange(of: isActive) { active in
                if active {
                    controller.show { FullscreenCaptionOverlay(vm: vm) }
                } else {
                    controller.hide()
                }
            }
            .onDisappear { controller.hide() }
    }
}

/// A transparent, non-interactive window that hosts the caption overlay above any
/// fullscreen video presentation.
private final class PassthroughWindow: UIWindow {
    override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? {
        nil
    }
}

@MainActor
private final class CaptionOverlayController {
    private var window: PassthroughWindow?

    func show<Content: View>(@ViewBuilder _ content: () -> Content) {
        guard window == nil, let scene = Self.activeScene() else { return }
        let host = UIHostingController(rootView: AnyView(content()))
        host.view.backgroundColor = .clear
        let window = PassthroughWindow(windowScene: scene)
        window.windowLevel = .statusBar + 1   // above the native fullscreen player
        window.backgroundColor = .clear
        window.rootViewController = host
        window.isHidden = false
        self.window = window
    }

    func hide() {
        window?.isHidden = true
        window = nil
    }

    private static func activeScene() -> UIWindowScene? {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        return scenes.first { $0.activationState == .foregroundActive } ?? scenes.first
    }
}

private struct FullscreenCaptionOverlay: View {
    @ObservedObject var vm: WhisperViewModel

    private var caption: String? {
        guard let line = vm.lines.last else { return nil }
        let text = (line.translation ?? line.source).trimmingCharacters(in: .whitespacesAndNewlines)
        return text.isEmpty ? nil : text
    }

    var body: some View {
        GeometryReader { geo in
            VStack {
                Spacer(minLength: 0)
                if let caption {
                    Text(caption)
                        .font(.system(size: fontSize(geo.size), weight: .semibold))
                        .foregroundStyle(.white)
                        .multilineTextAlignment(.center)
                        .lineLimit(3)
                        .truncationMode(.head)
                        .minimumScaleFactor(0.6)
                        .shadow(color: .black.opacity(0.7), radius: 5, y: 1)
                        .padding(.horizontal, 20)
                        .padding(.vertical, 12)
                        .background(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .fill(Color.black.opacity(0.5))
                        )
                        .frame(maxWidth: maxWidth(geo.size))
                        .padding(.bottom, 16)
                        .transition(.opacity)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
        }
        .animation(.easeOut(duration: 0.2), value: caption)
    }

    private func maxWidth(_ size: CGSize) -> CGFloat {
        min(size.width * 0.9, 760)
    }

    private func fontSize(_ size: CGSize) -> CGFloat {
        min(max(min(size.width, size.height) * 0.052, 17), 30)
    }
}
