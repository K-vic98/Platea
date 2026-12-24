// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

import Foundation
import PlateaPaging

extension Market {
    private var isFeatured: Bool { query.isEmpty && selection == .all && order == .featured }
    var canUpdateShelf: Bool { isFeatured && page.items.count >= 4 }

    private func priced(_ item: Coffee) -> Coffee {
        guard shelfUpdated, item.id == 3 else { return item }
        var offer = item
        offer.previousPrice = item.price
        offer.price -= 300
        return offer
    }

    private func shelf(_ items: [Coffee]) -> [Coffee] {
        guard shelfUpdated, items.count >= 4 else { return items }
        var updated = items
        updated.swapAt(0, 2)
        updated[1] = Coffee.guest
        updated[3] = priced(updated[3])
        return updated
    }

    var displayed: [Coffee] { isFeatured ? shelf(page.items) : page.items }
    private var inventory: [Coffee] { (Coffee.all + [.guest]).map(priced) }
    var inBag: [Coffee] { inventory.filter { bag[$0.id] != nil } }
    var saved: [Coffee] { inventory.filter { favorites.contains($0.id) } }

    var results: [Coffee] {
        let term = query.trimmingCharacters(in: .whitespacesAndNewlines)
        let source = isFeatured ? Coffee.all : shelf(Coffee.all)
        let filtered = source.filter {
            let category = selection == .all || selection == $0.brew || (selection == .berries && $0.berry)
            let label = "\($0.name) \($0.info) \($0.notes)"
            return category && (term.isEmpty || label.localizedStandardContains(term))
        }
        switch order {
        case .featured: return filtered
        case .low: return filtered.sorted { $0.price < $1.price }
        case .high: return filtered.sorted { $0.price > $1.price }
        }
    }

    func response(to request: Page.Request) -> Page.Event {
        let all = results
        let start = min(request.cursor ?? 0, all.count)
        let end = min(start + Self.pageSize, all.count)
        return .loaded(request, items: Array(all[start..<end]), next: end < all.count ? end : nil)
    }
}
