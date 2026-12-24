// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

import UIKit

@main
final class TVApp: UIResponder, UIApplicationDelegate {
    func application(
        _ application: UIApplication, configurationForConnecting session: UISceneSession,
        options: UIScene.ConnectionOptions
    ) -> UISceneConfiguration {
        let config = UISceneConfiguration(name: nil, sessionRole: session.role)
        config.delegateClass = TVScene.self
        return config
    }
}
