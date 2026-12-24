// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

@MainActor
final class ShopStore {
    var market = Market()
    var quantityChanged: (@MainActor (Int) -> Void)?

    func change(_ coffee: Coffee, by delta: Int) {
        market.change(coffee.id, by: delta)
        quantityChanged?(market.quantity)
    }

    func complete() {
        market.completeDemo()
        quantityChanged?(0)
    }
}
