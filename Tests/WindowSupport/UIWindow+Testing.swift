// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

import Testing
import UIKit

extension UIWindow {
    /// Let UIKit complete the appearance transition before a short test can hide its window.
    func showForTesting(_ screen: UIViewController) async throws {
        let host = ScreenHost()
        rootViewController = host
        host.addChild(screen)
        screen.view.frame = host.view.bounds
        screen.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        host.view.addSubview(screen.view)
        screen.didMove(toParent: host)
        isHidden = false
        for _ in 0..<150 where !host.appeared { try await Task.sleep(for: .milliseconds(20)) }
        try #require(host.appeared)
    }
}
