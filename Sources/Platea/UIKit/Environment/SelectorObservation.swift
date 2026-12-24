// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

#if canImport(UIKit)
    import UIKit

    /// Older UIKit posts these events synchronously on the main thread.
    @MainActor
    final class SelectorObservation: NSObject, GridObservation {
        private let center: NotificationCenter
        private var scene: (@MainActor (UIScene, Bool) -> Void)?
        private var accessibility: (@MainActor () -> Void)?

        init(center: NotificationCenter, scene: @escaping @MainActor (UIScene, Bool) -> Void) {
            self.center = center
            self.scene = scene
            super.init()
            for name in [UIScene.willDeactivateNotification, UIScene.didActivateNotification] {
                center.addObserver(self, selector: #selector(sceneChanged), name: name, object: nil)
            }
        }

        init(center: NotificationCenter, motion: Bool, accessibility: @escaping @MainActor () -> Void) {
            self.center = center
            self.accessibility = accessibility
            super.init()
            var names = [
                UIAccessibility.voiceOverStatusDidChangeNotification,
                UIAccessibility.switchControlStatusDidChangeNotification,
            ]
            if motion { names.append(UIAccessibility.reduceMotionStatusDidChangeNotification) }
            for name in names {
                center.addObserver(self, selector: #selector(settingsChanged), name: name, object: nil)
            }
        }

        deinit { center.removeObserver(self) }

        @objc private func sceneChanged(_ notification: Notification) {
            guard let source = notification.object as? UIScene else { return }
            scene?(source, notification.name == UIScene.didActivateNotification)
        }

        @objc private func settingsChanged(_ notification: Notification) { accessibility?() }
    }
#endif
