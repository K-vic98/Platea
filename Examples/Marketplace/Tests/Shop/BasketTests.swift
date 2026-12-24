// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

import Platea
import Testing
import UIKit

@testable import Marketplace

extension ShopScreenTests {
    @Test("Open a product, save it to favorites and update its quantity in the cart")
    func shopToBasket() async throws {
        let scene = try #require(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let window = UIWindow(windowScene: scene)
        let tabs = MarketTabs()
        tabs.traitOverrides.preferredContentSizeCategory = .large
        try await window.showForTesting(tabs)
        defer { window.isHidden = true }
        let screens = try #require(tabs.viewControllers as? [UINavigationController])
        func collection(_ index: Int) throws -> PlateaController {
            let screen = try #require(screens[index].topViewController as? MarketController)
            screen.loadViewIfNeeded()
            return try #require(screen.children.compactMap { $0 as? PlateaController }.first)
        }
        let shop = try #require(screens.first?.topViewController as? MarketController)
        let grid = try collection(0)
        let view = grid.collectionView
        let first = IndexPath(item: 0, section: 0)
        try await waitFor { view.cellForItem(at: first)?.accessibilityIdentifier == "lot-0" }
        let card = try #require(view.cellForItem(at: first))
        #expect(type(of: card) == UICollectionViewCell.self)
        grid.gridView.collectionView(view, performPrimaryActionForItemAt: first)
        try await waitFor {
            shop.presentedViewController?.view.window != nil
                && shop.presentedViewController?.transitionCoordinator == nil
        }
        let nav = try #require(shop.presentedViewController as? UINavigationController)
        let detail = try #require(nav.topViewController as? CoffeeDetail)
        #expect(detail.navigationItem.title == "North")
        detail.toggle?()
        detail.add?()
        shop.dismiss(animated: false)
        try await waitFor { shop.presentedViewController == nil }
        #expect(screens[2].tabBarItem.badgeValue == "1")

        tabs.selectedIndex = 1
        let saved = try collection(1).collectionView
        try await waitFor {
            saved.cellForItem(at: first)?.accessibilityIdentifier == "lot-0" && tabs.transitionCoordinator == nil
        }
        tabs.selectedIndex = 2
        let bag = try collection(2).collectionView
        try await waitFor {
            bag.cellForItem(at: first) is UICollectionViewListCell && tabs.transitionCoordinator == nil
        }
        let line = try #require(bag.cellForItem(at: first) as? UICollectionViewListCell)
        #expect(line.accessories.count == 1)
        func stepper(in view: UIView) -> UIStepper? {
            if let control = view as? UIStepper { return control }
            for child in view.subviews {
                if let found = stepper(in: child) { return found }
            }
            return nil
        }
        try await waitFor { stepper(in: line) != nil }
        let control = try #require(stepper(in: line))
        control.value = 2
        control.sendActions(for: .valueChanged)
        #expect(screens[2].tabBarItem.badgeValue == "2")
    }
}
