// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

import Platea
import UIKit

final class TVScene: UIResponder, UIWindowSceneDelegate {
    var window: UIWindow?

    func scene(_ scene: UIScene, willConnectTo session: UISceneSession, options: UIScene.ConnectionOptions) {
        guard let scene = scene as? UIWindowScene else { return }
        let window = UIWindow(windowScene: scene)
        let grid = PlateaController()
        do {
            if ProcessInfo.processInfo.arguments.contains("-cinema") {
                try TVCinema.configure(grid)
            } else {
                try TVCatalog.configure(grid)
                try grid.render(TVCatalog.sections(Coffee.all))
            }
        } catch {
            preconditionFailure("Invalid local shelf: \(error)")
        }
        window.rootViewController = grid
        self.window = window
        window.makeKeyAndVisible()
    }
}
