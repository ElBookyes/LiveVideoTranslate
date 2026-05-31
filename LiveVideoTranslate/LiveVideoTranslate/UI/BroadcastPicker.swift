//
//  BroadcastPicker.swift
//  LiveVideoTranslate
//
//  Created by Yordan Tuparov on 31.05.26.
//

import Foundation
import SwiftUI
import Combine
import ReplayKit

extension Notification.Name {
    static let broadcastDidStart = Notification.Name("LVT.broadcast.didStart.local")
    static let broadcastDidFinish = Notification.Name("LVT.broadcast.didFinish.local")
}

@MainActor
final class BroadcastController: ObservableObject {
    let picker: RPSystemBroadcastPickerView = {
        let p = RPSystemBroadcastPickerView(frame: CGRect(x: 0, y: 0, width: 60, height: 60))
        p.preferredExtension = Constants.audioExtensionId
        p.showsMicrophoneButton = false
        return p
    }()

    init() {
        let center = CFNotificationCenterGetDarwinNotifyCenter()
        let observer = Unmanaged.passUnretained(self).toOpaque()

        // The Darwin callback is a C function pointer (cannot capture self), so it just
        // re-posts a local notification. Names MUST match those posted in SampleHandler.
        CFNotificationCenterAddObserver(center, observer,
            { _, _, _, _, _ in
                NotificationCenter.default.post(name: .broadcastDidStart, object: nil)
            },
            "LVT.broadcast.started" as CFString, nil, .deliverImmediately)

        CFNotificationCenterAddObserver(center, observer,
            { _, _, _, _, _ in
                NotificationCenter.default.post(name: .broadcastDidFinish, object: nil)
            },
            "LVT.broadcast.finished" as CFString, nil, .deliverImmediately)
    }

    deinit {
        CFNotificationCenterRemoveEveryObserver(
            CFNotificationCenterGetDarwinNotifyCenter(),
            Unmanaged.passUnretained(self).toOpaque()
        )
    }

    // Presents the iOS system broadcast sheet by firing the picker's internal button.
    func presentPicker() {
        for subview in picker.subviews {
            if let button = subview as? UIButton {
                button.sendActions(for: .touchUpInside)
                return
            }
        }
    }
}

// Renders the (effectively invisible) picker so it lives in the view hierarchy.
struct BroadcastPickerHost: UIViewRepresentable {
    let controller: BroadcastController
    func makeUIView(context: Context) -> RPSystemBroadcastPickerView { controller.picker }
    func updateUIView(_ uiView: RPSystemBroadcastPickerView, context: Context) {}
}
