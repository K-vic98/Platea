// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

import Platea
import Testing
import UIKit

@testable import Marketplace

extension ShopScreenTests {
    @Test("The shop keeps products during a pull and finishes the control when the page arrives")
    func shopRefresh() async throws {
        let scene = try #require(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let window = UIWindow(windowScene: scene)
        let store = ShopStore()
        let shop = MarketController(tab: .shop, store: store)
        try await window.showForTesting(shop)
        defer { window.isHidden = true }
        let grid = try #require(shop.children.compactMap { $0 as? PlateaController }.first)
        let view = grid.collectionView
        let control = try #require(view.refreshControl)
        // On a tall window another page can finish while the previous snapshot is still animating.
        try await waitFor {
            let page = store.market.page
            guard !page.items.isEmpty, page.activeRequest == nil, view.numberOfSections > 0 else { return false }
            return view.numberOfItems(inSection: 0) == page.items.count
        }
        let before = store.market.page.items
        control.beginRefreshing()
        control.sendActions(for: .valueChanged)
        try await waitFor { store.market.page.activeRequest?.load == .refresh }
        #expect(control.isRefreshing && !grid.isLoading)
        #expect(store.market.page.items == before)
        #expect(view.numberOfItems(inSection: 0) == before.count)
        try await waitFor { !control.isRefreshing }
        #expect(store.market.page.activeRequest?.load != .refresh)
        #expect(!store.market.page.items.isEmpty && !grid.isLoading)
    }

    @Test("Apply, undo and replace placeholders using the same collection")
    func animatedShelf() async throws {
        let scene = try #require(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let window = UIWindow(windowScene: scene)
        let store = ShopStore()
        let shop = MarketController(tab: .shop, store: store)
        shop.traitOverrides.preferredContentSizeCategory = .large
        try await window.showForTesting(UINavigationController(rootViewController: shop))
        defer { window.isHidden = true }
        shop.loadViewIfNeeded()
        let grid = try #require(shop.children.compactMap { $0 as? PlateaController }.first)
        let view = grid.collectionView
        let first = IndexPath(item: 0, section: 0)
        let second = IndexPath(item: 1, section: 0)
        try await waitFor { view.cellForItem(at: first)?.accessibilityIdentifier == "lot-0" }
        let origin = view.contentOffset
        let previous = store.market.page
        shop.updateShelf()
        #expect(store.market.page == previous)
        try await waitFor {
            view.cellForItem(at: first)?.accessibilityIdentifier == "lot-2"
                && view.cellForItem(at: second)?.accessibilityIdentifier == "lot-26"
        }
        #expect(view.numberOfItems(inSection: 0) >= 8)
        #expect(view.visibleCells.allSatisfy { $0.accessibilityLabel != "Loading" })
        shop.updateShelf()
        try await waitFor { view.cellForItem(at: first)?.accessibilityIdentifier == "lot-0" }
        #expect(view.contentOffset == origin)
        shop.previewSkeleton()
        try await waitFor { view.cellForItem(at: first)?.accessibilityIdentifier == "placeholder-0" }
        #expect(view.cellForItem(at: first)?.isUserInteractionEnabled == false)
        #expect(!grid.gridView.collectionView(view, canFocusItemAt: first))
        #expect(view.visibleCells.filter(\.isAccessibilityElement).count == 1)
        try await waitFor { view.cellForItem(at: first)?.accessibilityIdentifier == "lot-0" }
        #expect(view.cellForItem(at: first)?.isUserInteractionEnabled == true)
        let search = try #require(shop.navigationItem.searchController)
        search.searchBar.text = "nyeri"
        shop.updateSearchResults(for: search)
        #expect(view.cellForItem(at: first)?.accessibilityIdentifier == "lot-0")
        try await waitFor { view.cellForItem(at: first)?.accessibilityIdentifier == "lot-2" }
        #expect(view.numberOfItems(inSection: 0) == 1)
        search.searchBar.text = "no matching coffee"
        shop.updateSearchResults(for: search)
        try await waitFor { grid.contentUnavailableConfiguration != nil && view.numberOfSections == 0 }
        let config = try #require(grid.contentUnavailableConfiguration as? UIContentUnavailableConfiguration)
        #expect(config.text == "No results")
        #expect(config.buttonProperties.primaryAction != nil)
        search.searchBar.text = ""
        shop.updateSearchResults(for: search)
        try await waitFor {
            grid.contentUnavailableConfiguration == nil
                && view.cellForItem(at: first)?.accessibilityIdentifier == "lot-0"
        }
    }
}
