// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

import PlateaPaging

struct Market {
    enum Tab: Int { case shop, saved, bag }
    enum Order: String, CaseIterable {
        case featured = "Featured"
        case low = "Price: Low to High"
        case high = "Price: High to Low"
    }
    enum Failure: Sendable { case offline }
    typealias Page = PageState<Coffee, Int, Failure>
    static let pageSize = 8

    var query = ""
    var selection = Selection.all
    var order = Order.featured
    var page = Page(listID: "beans")
    private(set) var favorites: Set<Int> = []
    private(set) var bag: [Int: Int] = [:]
    private(set) var shelfUpdated = false

    mutating func updateShelf() {
        guard canUpdateShelf else { return }
        shelfUpdated.toggle()
    }

    var quantity: Int { bag.values.reduce(0, +) }
    var total: Int { inBag.reduce(0) { $0 + $1.price * bag[$1.id, default: 0] } }

    mutating func toggleFavorite(_ id: Int) {
        if !favorites.insert(id).inserted { favorites.remove(id) }
    }

    mutating func change(_ id: Int, by delta: Int) {
        let value = bag[id, default: 0] + delta
        bag[id] = value > 0 ? value : nil
    }

    mutating func completeDemo() { bag.removeAll() }
}
