// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

import Platea
import Testing
import UIKit

@testable import Marketplace

extension ShopScreenTests {
    @Test("Catalog repeat waits for the last page, keeps one store and can be disabled")
    func catalogLoop() async throws {
        let scene = try #require(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let window = UIWindow(windowScene: scene)
        // Keep the end of the first page offscreen until this test explicitly requests it.
        window.frame = CGRect(x: 0, y: 0, width: 390, height: 400)
        let store = ShopStore()
        let shop = MarketController(tab: .shop, store: store)
        shop.traitOverrides.preferredContentSizeCategory = .large
        shop.traitOverrides.horizontalSizeClass = .compact
        try await window.showForTesting(shop)
        defer { window.isHidden = true }
        let grid = try #require(shop.children.compactMap { $0 as? PlateaController }.first)
        let view = grid.collectionView
        view.isPrefetchingEnabled = false
        try await waitFor {
            store.market.page.canLoadMore && view.numberOfSections == 2
                && view.numberOfItems(inSection: 0) == store.market.page.items.count
        }
        shop.toggleCatalogRepeat()
        #expect(view.numberOfItems(inSection: 0) == store.market.page.items.count)
        #expect(store.market.page.items.count < Coffee.all.count)
        for _ in 0..<Coffee.all.count where store.market.page.items.count < Coffee.all.count {
            let count = store.market.page.items.count
            grid.gridView.collectionView(view, prefetchItemsAt: [.init(item: count - 1, section: 0)])
            try await waitFor { store.market.page.items.count > count && view.numberOfItems(inSection: 0) > count }
        }
        try await waitFor { view.numberOfItems(inSection: 0) > Coffee.all.count }
        #expect(store.market.page.items.count == Coffee.all.count)
        shop.toggleCatalogRepeat()
        try await waitFor { view.numberOfItems(inSection: 0) == Coffee.all.count }
    }

    @Test("Product artwork and the list cutoff follow safe width at a constant window size")
    func shopSafeArea() async throws {
        let scene = try #require(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let window = UIWindow(windowScene: scene)
        window.frame = CGRect(x: 0, y: 0, width: 800, height: 720)
        let shop = MarketController(tab: .shop, store: ShopStore())
        shop.traitOverrides.horizontalSizeClass = .regular
        shop.traitOverrides.preferredContentSizeCategory = .large
        try await window.showForTesting(shop)
        defer { window.isHidden = true }
        let grid = try #require(shop.children.compactMap { $0 as? PlateaController }.first)
        let view = grid.collectionView
        let first = IndexPath(item: 0, section: 0)

        func check(inset: CGFloat, list: Bool) async throws {
            shop.additionalSafeAreaInsets = .init(top: 0, left: inset, bottom: 0, right: inset)
            shop.view.layoutIfNeeded()
            try await waitFor {
                let width = 800 - 2 * inset
                guard abs(view.safeAreaLayoutGuide.layoutFrame.width - width) < 1,
                    let cell = view.cellForItem(at: first), cell.accessibilityIdentifier == "lot-0"
                else { return false }
                if list { return cell is UICollectionViewListCell }
                guard let button = cell.contentView.subviews.compactMap({ $0 as? UIButton }).first,
                    let image = button.configuration?.image,
                    let column = GridSpacing.standard.columnWidth(in: width, columns: 4)
                else { return false }
                return abs(cell.bounds.width - column) < 1 && abs(image.size.width - column) < 1
            }
        }

        try await check(inset: 0, list: false)
        try await check(inset: 40, list: false)
        try await check(inset: 100, list: true)
        try await check(inset: 0, list: false)
    }

    @Test("Switch to a list for accessibility sizes and return to the same grid")
    func dynamicType() async throws {
        let scene = try #require(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let window = UIWindow(windowScene: scene)
        let shop = MarketController(tab: .shop, store: ShopStore())
        try await window.showForTesting(shop)
        defer { window.isHidden = true }
        shop.loadViewIfNeeded()
        let grid = try #require(shop.children.compactMap { $0 as? PlateaController }.first)
        let view = grid.collectionView
        let first = IndexPath(item: 0, section: 0)
        shop.traitOverrides.preferredContentSizeCategory = .large
        try await waitFor { view.cellForItem(at: first)?.accessibilityIdentifier == "lot-0" }
        let label = try #require(view.cellForItem(at: first)?.accessibilityLabel)
        shop.traitOverrides.preferredContentSizeCategory = .accessibilityExtraExtraExtraLarge
        try await waitFor { view.cellForItem(at: first) is UICollectionViewListCell }
        #expect(view.cellForItem(at: first)?.accessibilityLabel == label)
        shop.traitOverrides.preferredContentSizeCategory = .large
        try await waitFor {
            guard let card = view.cellForItem(at: first) else { return false }
            return type(of: card) == UICollectionViewCell.self && card.accessibilityIdentifier == "lot-0"
        }
    }

    @Test("Regenerate the product artwork when appearance changes")
    func productAppearance() async throws {
        let scene = try #require(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let window = UIWindow(windowScene: scene)
        let coffee = try #require(Coffee.all.first)
        let detail = CoffeeDetail(coffee: coffee, saved: false)
        detail.overrideUserInterfaceStyle = .light
        try await window.showForTesting(detail)
        defer { window.isHidden = true }
        detail.view.layoutIfNeeded()
        let art = try #require(
            detail.view.subviews.compactMap { $0 as? UIScrollView }.first?
                .subviews.compactMap { $0 as? UIStackView }.first?.arrangedSubviews.compactMap { $0 as? UIImageView }
                .first)
        let original = try #require(art.image)
        detail.overrideUserInterfaceStyle = .dark
        try await waitFor { art.image != nil && art.image !== original }
    }
}
