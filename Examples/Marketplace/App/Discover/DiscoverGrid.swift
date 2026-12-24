// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

import Platea
import UIKit

@MainActor
enum DiscoverGrid {
    static func register(
        in grid: PlateaController,
        onSelect: @escaping @MainActor (Coffee) -> Void,
        onRetry: @escaping @MainActor (String) -> Void
    ) throws {
        try grid.register(ShelfHeading.self, cell: UICollectionViewListCell.self) { cell, heading in
            var config = UIListContentConfiguration.cell()
            config.text = heading.title
            config.textProperties.numberOfLines = 0
            let descriptor = UIFontDescriptor.preferredFontDescriptor(withTextStyle: .title2)
            config.textProperties.font = UIFont(
                descriptor: descriptor.withSymbolicTraits(.traitBold) ?? descriptor, size: 0)
            cell.contentConfiguration = config
            cell.isAccessibilityElement = true
            cell.accessibilityLabel = heading.title
            cell.accessibilityTraits = .header
        }
        try grid.registerCoffee(onSelect: onSelect)
        try grid.register(ShelfStatus.self, cell: UICollectionViewListCell.self) { cell, status in
            var config = UIListContentConfiguration.valueCell()
            config.text = status.retry ? "Couldn’t load this shelf" : "Loading…"
            config.textProperties.color = .secondaryLabel
            config.textProperties.numberOfLines = 0
            config.secondaryText = status.retry ? "Try again" : nil
            config.secondaryTextProperties.color = .tintColor
            cell.contentConfiguration = config
            cell.isAccessibilityElement = true
            cell.accessibilityLabel =
                status.retry ? "Couldn’t load \(status.section). Try again" : "Loading \(status.section)"
            cell.accessibilityTraits = status.retry ? .button : .staticText
            cell.isUserInteractionEnabled = status.retry
            cell.accessibilityIdentifier = status.retry ? "retry-\(status.section)" : "loading-\(status.section)"
        } onSelect: { selection in
            if selection.model.retry { onRetry(selection.model.section) }
        }
    }

    static func sections(
        for shelves: [DiscoverLoader.Shelf], favorites: Set<Int>, inserted: Bool, traits: UITraitCollection
    ) -> [GridSection] {
        shelves.flatMap { shelf -> [GridSection] in
            var blocks = [
                GridSection(
                    id: "title.\(shelf.sectionID)", layout: .fitted(estimatedHeight: 50),
                    items: [ShelfHeading(title: shelf.sectionID)])
            ]
            if var coffee = shelf.value {
                if inserted && shelf.sectionID == "Filter coffee" { coffee.insert(.guest, at: 0) }
                let size = traits.preferredContentSizeCategory
                let cards = coffee.map {
                    Card(
                        coffee: $0, saved: favorites.contains($0.id), width: 148,
                        typeSize: size, style: traits.userInterfaceStyle)
                }
                if size.isAccessibilityCategory {
                    blocks.append(.init(id: shelf.sectionID, layout: .list, items: cards.map(Row.init)))
                } else {
                    let text = [UIFont.TextStyle.subheadline, .subheadline, .footnote, .headline].map {
                        ceil(UIFont.preferredFont(forTextStyle: $0, compatibleWith: traits).lineHeight)
                    }
                    blocks.append(
                        .init(
                            id: shelf.sectionID, layout: .rail(width: 148, height: 164 + text.reduce(0, +)),
                            items: cards))
                }
            }
            if shelf.phase != .ready {
                let status = ShelfStatus(section: shelf.sectionID, retry: shelf.phase == .failed(.offline))
                blocks.insert(.init(id: "status.\(shelf.sectionID)", layout: .list, items: [status]), at: 1)
            }
            return blocks
        }
    }
}
