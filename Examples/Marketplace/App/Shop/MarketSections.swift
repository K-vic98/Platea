// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

import Platea
import UIKit

@MainActor
struct MarketSections {
    typealias EmptyState = (title: String, image: String, action: String)

    let market: Market
    let width: CGFloat
    let traits: UITraitCollection
    let listMode: Bool
    let repeatsCatalog: Bool
    let previewingSkeleton: Bool

    private var size: UIContentSizeCategory { traits.preferredContentSizeCategory }
    private var style: UIUserInterfaceStyle { traits.userInterfaceStyle }

    func make(for section: Market.Tab, products: [Coffee]) -> (sections: [GridSection], empty: EmptyState?) {
        var sections: [GridSection] = []
        var empty: EmptyState?
        switch section {
        case .shop:
            sections.append(cards(products, id: "catalog"))
            switch market.page.phase {
            case .failed: sections.append(notice("You’re offline. Try again", .retry))
            case .ready where market.page.isEmpty: empty = ("No results", "magnifyingglass", "Clear filters")
            case .ready where market.page.canLoadMore: sections.append(notice("Show more", .more))
            default: break
            }
        case .saved:
            let saved = market.saved
            sections.append(cards(saved, id: "saved"))
            if saved.isEmpty { empty = ("No favorites yet", "heart", "Browse coffee") }
        case .bag:
            if market.quantity == 0 {
                empty = ("Your cart is empty", "cart", "Browse coffee")
            } else {
                let lines = market.inBag.map {
                    Line(coffee: $0, count: market.bag[$0.id, default: 0], typeSize: size, style: style)
                }
                sections.append(.init(id: "bag", layout: .list, items: lines))
                sections.append(notice("Demo checkout · \(Coffee.dollars(market.total))", .finish))
            }
        }
        return (sections, empty)
    }

    func notice(_ text: String, _ action: Notice.Action) -> GridSection {
        let font = UIFont.preferredFont(forTextStyle: .body, compatibleWith: traits)
        let bounds = (text as NSString).boundingRect(
            with: .init(width: max(1, width - 90), height: .greatestFiniteMagnitude),
            options: [.usesLineFragmentOrigin, .usesFontLeading], attributes: [.font: font], context: nil
        )
        let height = max(50, ceil(bounds.height) + 32)
        return GridSection(
            id: "message", layout: .fullWidth(height: height), items: [Notice(text: text, action: action)])
    }

    private func placeholders(layout: GridLayout, size: CGSize, list: Bool) -> GridSection {
        let items = (0..<Market.pageSize).map { Placeholder(index: $0, size: size, list: list, style: style) }
        return GridSection(id: "catalog", layout: layout, items: items)
    }

    private func cards(_ coffee: [Coffee], id: String) -> GridSection {
        let regular = traits.horizontalSizeClass == .regular
        let cardWidth = floor(GridSpacing.standard.columnWidth(in: width, columns: regular ? 4 : 2) ?? 0)
        let items = coffee.map {
            Card(
                coffee: $0, saved: market.favorites.contains($0.id), width: cardWidth,
                typeSize: size, style: style)
        }
        let list = listMode || size.isAccessibilityCategory || cardWidth < 142
        if previewingSkeleton && list {
            return placeholders(
                layout: .fullWidth(height: 84), size: CGSize(width: max(80, width - 32), height: 84), list: true
            )
        }
        if list {
            return GridSection(id: id, layout: .list, items: items.map(Row.init))
        }

        let fonts: [UIFont.TextStyle] = [.subheadline, .footnote, .headline]
        let textHeight = fonts.map {
            ceil(UIFont.preferredFont(forTextStyle: $0, compatibleWith: traits).lineHeight)
        }
        let height = min(cardWidth, 224) + textHeight.reduce(0, +) + textHeight[0] + 14
        let loop =
            id == "catalog" && repeatsCatalog && market.page.phase == .ready
            && market.page.next == nil && !previewingSkeleton
        let layout: GridLayout =
            loop
            ? .loopingGrid(columns: regular ? 4 : 2, height: height)
            : .grid(compact: 2, regular: 4, height: height)
        if previewingSkeleton {
            return placeholders(layout: layout, size: CGSize(width: cardWidth, height: height), list: false)
        }
        return GridSection(id: id, layout: layout, items: items)
    }
}
