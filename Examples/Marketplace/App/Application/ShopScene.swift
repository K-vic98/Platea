// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

import UIKit

final class ShopScene: UIResponder, UIWindowSceneDelegate {
    var window: UIWindow?

    func scene(_ scene: UIScene, willConnectTo session: UISceneSession, options: UIScene.ConnectionOptions) {
        guard let scene = scene as? UIWindowScene else { return }
        let window = UIWindow(windowScene: scene)
        #if DEBUG
            switch ProcessInfo.processInfo.environment["BEANS_TEST_APPEARANCE"] {
            case "dark": window.overrideUserInterfaceStyle = .dark
            case "light": window.overrideUserInterfaceStyle = .light
            default: break
            }
        #endif
        window.rootViewController = MarketTabs()
        self.window = window
        window.makeKeyAndVisible()
    }
}
