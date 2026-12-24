// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

#if canImport(UIKit)
    import UIKit
    @testable import Platea

    @MainActor
    final class GridSettingsProbe {
        let center = NotificationCenter()
        var settings = GridAccessibility()
        var environment: GridEnvironment {
            GridEnvironment(center: center, accessibility: { self.settings })
        }

        func send(_ name: Notification.Name) {
            center.post(name: name, object: nil)
        }
    }
#endif
