// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

import Platea
import UIKit

struct Row: GridItemModel {
    let card: Card
    var slotID: String { card.slotID }
}

extension Display {
    static func row(_ cell: UICollectionViewListCell, _ row: Row) {
        let coffee = row.card.coffee
        var config = cell.defaultContentConfiguration()
        config.text = coffee.name
        config.textProperties.numberOfLines = 0
        config.secondaryText = coffee.info + "\n" + coffee.priceLabel
        if let original = coffee.previousPrice {
            config.secondaryText? += " (was \(Coffee.dollars(original)))"
        }
        config.secondaryTextProperties.numberOfLines = 0
        if !row.card.typeSize.isAccessibilityCategory {
            config.image = PackArt.image(coffee, size: .init(width: 64, height: 72), traits: cell.traitCollection)
        }
        cell.contentConfiguration = config
        cell.accessories = [.disclosureIndicator()]
        cell.isAccessibilityElement = true
        cell.accessibilityLabel = row.card.spokenDescription
        cell.accessibilityTraits = .button
        cell.accessibilityIdentifier = row.slotID
    }
}
