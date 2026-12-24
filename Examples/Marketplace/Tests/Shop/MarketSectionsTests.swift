// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

import Testing
import UIKit

@testable import Marketplace

extension ShopScreenTests {
    @Test("Cart sections show a checkout action only while there are products")
    func cartSections() throws {
        var market = Market()
        let coffee = try #require(Coffee.all.first)
        func layout() -> MarketSections {
            MarketSections(
                market: market, width: 390, traits: UITraitCollection(preferredContentSizeCategory: .large),
                listMode: false, repeatsCatalog: false, previewingSkeleton: false)
        }

        market.change(coffee.id, by: 2)
        let cart = layout().make(for: .bag, products: [])
        #expect(cart.empty == nil)
        #expect(cart.sections.map(\.id) == ["bag", "message"])
        let line = try #require(cart.sections.first?.items.first as? Line)
        #expect(line.coffee == coffee && line.count == 2)
        let checkout = try #require(cart.sections.last?.items.first as? Notice)
        #expect(checkout.action == .finish)
        #expect(checkout.text.contains(Coffee.dollars(coffee.price * 2)))

        market.completeDemo()
        let afterCheckout = layout().make(for: .bag, products: [])
        #expect(afterCheckout.sections.isEmpty)
        #expect(afterCheckout.empty?.action == "Browse coffee")
    }
}
