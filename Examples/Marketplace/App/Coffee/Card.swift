// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

import Platea
import UIKit

struct Card: GridItemModel {
    let coffee: Coffee
    let saved: Bool
    let width: CGFloat
    let typeSize: UIContentSizeCategory
    let style: UIUserInterfaceStyle
    var slotID: String { "lot-\(coffee.id)" }
    var imageSize: CGSize { .init(width: width, height: min(width, 224)) }

    var spokenDescription: String {
        var value = "\(coffee.name), \(coffee.info), \(coffee.priceLabel)"
        if let previous = coffee.previousPrice { value += ", previously \(Coffee.dollars(previous))" }
        if saved { value += ", in favorites" }
        return value
    }
}

extension Display {
    static func card(_ cell: UICollectionViewCell, _ card: Card) {
        let coffee = card.coffee
        var config = UIButton.Configuration.plain()
        config.baseForegroundColor = .label
        config.contentInsets = .zero
        config.image = PackArt.image(coffee, size: card.imageSize, traits: cell.traitCollection)
        config.imagePlacement = .top
        config.imagePadding = 8
        config.titlePadding = 2
        config.titleAlignment = .center
        config.titleLineBreakMode = .byWordWrapping
        var name = AttributedString(coffee.name)
        name.font = UIFont.preferredFont(forTextStyle: .subheadline, compatibleWith: cell.traitCollection)
        var details = AttributedString(coffee.roaster + " · 250 g\n")
        details.foregroundColor = .secondaryLabel
        details.font = UIFont.preferredFont(forTextStyle: .footnote, compatibleWith: cell.traitCollection)
        var price = AttributedString(coffee.priceLabel)
        price.font = UIFont.preferredFont(forTextStyle: .headline, compatibleWith: cell.traitCollection)
        if let original = coffee.previousPrice {
            price.foregroundColor = .systemGreen
            var before = AttributedString(Coffee.dollars(original))
            before.font = UIFont.preferredFont(forTextStyle: .footnote, compatibleWith: cell.traitCollection)
            before.foregroundColor = .secondaryLabel
            before.uiKit.strikethroughStyle = NSUnderlineStyle.single
            price = before + AttributedString("  ") + price
        }
        config.attributedTitle = name
        config.attributedSubtitle = details + price
        show(config, in: cell, label: card.spokenDescription)
        cell.accessibilityIdentifier = card.slotID
    }
}
