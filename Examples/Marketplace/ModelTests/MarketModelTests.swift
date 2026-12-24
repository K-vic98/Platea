// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

import PlateaPaging
import Testing

#if SWIFT_PACKAGE
    @testable import BeansModel
#else
    @testable import Marketplace
#endif

struct MarketTests {
    @Test("Load the full catalog in three pages without duplicates")
    func allPages() throws {
        var shop = Market()
        for index in 0..<3 {
            let requestValue = shop.page.reduce(index == 0 ? .appeared : .nearEnd)
            let request = try #require(requestValue)
            let extra = shop.page.reduce(.nearEnd)
            #expect(extra == nil)
            _ = shop.page.reduce(shop.response(to: request))
            #expect(shop.page.items.count == (index + 1) * 8)
        }
        #expect(shop.page.items == Coffee.all)
        #expect(Set(shop.page.items.map(\.id)).count == 24)
        let extra = shop.page.reduce(.nearEnd)
        #expect(extra == nil)
    }

    @Test("Ignore a late response after a filter change")
    func lateResponse() throws {
        var shop = Market()
        let oldValue = shop.page.reduce(.appeared)
        let old = try #require(oldValue)
        let pending = shop.response(to: old)
        _ = shop.page.reduce(.reset)
        shop.selection = .decaf
        let requestValue = shop.page.reduce(.appeared)
        let request = try #require(requestValue)
        _ = shop.page.reduce(pending)
        #expect(shop.page.items.isEmpty)
        _ = shop.page.reduce(shop.response(to: request))
        #expect(shop.page.items.count == 4)
        #expect(shop.page.items.allSatisfy { $0.brew == .decaf })
    }

    @Test("Combine filters, search and sorting, including an empty result")
    func filter() {
        var shop = Market()
        shop.selection = .berries
        shop.query = " kenya "
        shop.order = .high
        #expect(shop.results.map(\.id) == [22, 2])
        shop.query = "chocolate cake"
        #expect(shop.results.isEmpty)
    }

    @Test("Retry a failed request")
    func retry() throws {
        var shop = Market()
        let requestValue = shop.page.reduce(.appeared)
        let request = try #require(requestValue)
        _ = shop.page.reduce(.failed(request, .offline))
        let retryValue = shop.page.reduce(.retry)
        let retry = try #require(retryValue)
        _ = shop.page.reduce(shop.response(to: retry))
        #expect(shop.page.items.count == 8)
    }

    @Test("Changing quantities and completing checkout preserve favorites")
    func basket() {
        var shop = Market()
        shop.toggleFavorite(1)
        shop.change(1, by: 2)
        shop.change(2, by: 1)
        #expect(shop.quantity == 3)
        #expect(shop.total == 4270)
        shop.change(2, by: -1)
        #expect(shop.inBag == [Coffee.all[1]])
        shop.completeDemo()
        #expect(shop.total == 0)
        #expect(shop.saved == [Coffee.all[1]])
    }

    @Test("Apply and undo a local shelf change without affecting the active page or saved IDs")
    func shelfUpdate() throws {
        var shop = Market()
        shop.updateShelf()
        #expect(!shop.shelfUpdated)
        let start = shop.page.reduce(.appeared)
        let request = try #require(start)
        _ = shop.page.reduce(shop.response(to: request))
        let page = shop.page
        shop.toggleFavorite(1)
        shop.change(3, by: 1)
        shop.updateShelf()
        #expect(shop.page == page)
        #expect(shop.displayed.prefix(4).map(\.id) == [2, 26, 0, 3])
        #expect(shop.saved.map(\.id) == [1])
        #expect(shop.total == 1300)
        let discounted = try #require(shop.displayed.first { $0.id == 3 })
        #expect(discounted.previousPrice == 1600)
        let next = shop.page.reduce(.nearEnd)
        let pending = try #require(next)
        shop.change(Coffee.guest.id, by: 1)
        shop.updateShelf()
        #expect(shop.page.activeRequest == pending)
        #expect(shop.total == 3350)
        #expect(shop.displayed == page.items)
        _ = shop.page.reduce(shop.response(to: pending))
        #expect(shop.displayed == Array(Coffee.all.prefix(16)))
        shop.updateShelf()
        shop.query = "Kivu"
        #expect(shop.results == [.guest])
        #expect(!shop.canUpdateShelf)
    }
}
