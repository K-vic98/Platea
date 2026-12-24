// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

import Testing
import UIKit

@testable import Marketplace

extension ShopScreenTests {
    @Test("Grid and list announce the same product, price change and favorite state")
    func productSemantics() throws {
        var coffee = try #require(Coffee.all.first)
        coffee.previousPrice = 1700
        let card = Card(coffee: coffee, saved: true, width: 168, typeSize: .large, style: .light)
        let grid = UICollectionViewCell(frame: CGRect(x: 0, y: 0, width: 168, height: 245))
        let list = UICollectionViewListCell(frame: grid.frame)
        Display.card(grid, card)
        Display.row(list, Row(card: card))
        for cell in [grid, list] {
            #expect(cell.isAccessibilityElement)
            #expect(cell.accessibilityTraits.contains(.button))
            let label = try #require(cell.accessibilityLabel)
            #expect(label.contains(coffee.name))
            #expect(label.contains(coffee.priceLabel))
            #expect(label.contains("previously $17.00"))
            #expect(label.contains("in favorites"))
        }
        #expect(grid.accessibilityLabel == list.accessibilityLabel)
    }
}
