// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

import UIKit

@MainActor
final class MarketTabs: UITabBarController {
    override var keyCommands: [UIKeyCommand]? {
        let tabs = (viewControllers ?? []).enumerated().map { index, controller in
            UIKeyCommand(
                title: controller.tabBarItem.title ?? "", action: #selector(selectTab(_:)),
                input: String(index + 1), modifierFlags: .command)
        }
        return (super.keyCommands ?? []) + tabs
    }

    @objc private func selectTab(_ command: UIKeyCommand) {
        guard let input = command.input, let number = Int(input),
            viewControllers?.indices.contains(number - 1) == true
        else { return }
        selectedIndex = number - 1
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        let store = ShopStore()
        func navigation(_ tab: Market.Tab, title: String, symbol: String) -> UINavigationController {
            let screen = MarketController(tab: tab, store: store)
            let nav = UINavigationController(rootViewController: screen)
            nav.navigationBar.prefersLargeTitles = true
            // Establish the requested stack before UIKit begins the first appearance transition.
            let arguments = ProcessInfo.processInfo.arguments
            if tab == .shop, arguments.contains("-cinema") {
                let cinema = CinemaController()
                cinema.hidesBottomBarWhenPushed = true
                nav.setViewControllers([screen, cinema], animated: false)
            } else if tab == .shop, arguments.contains("-discover") {
                nav.setViewControllers([screen, DiscoverController(store: store)], animated: false)
            }
            nav.tabBarItem = UITabBarItem(
                title: title, image: UIImage(systemName: symbol),
                selectedImage: UIImage(systemName: symbol + ".fill"))
            return nav
        }
        let bag = navigation(.bag, title: "Cart", symbol: "bag")
        store.quantityChanged = { [weak bag] count in
            bag?.tabBarItem.badgeValue = count == 0 ? nil : String(count)
        }
        viewControllers = [
            navigation(.shop, title: "Shop", symbol: "square.grid.2x2"),
            navigation(.saved, title: "Favorites", symbol: "heart"),
            bag,
        ]
    }
}

#if DEBUG
    @available(iOS 17.0, *)
    #Preview("Marketplace") { MarketTabs() }
#endif
