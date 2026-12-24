// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

import Platea
import UIKit

struct Line: GridItemModel {
    let coffee: Coffee
    let count: Int
    let typeSize: UIContentSizeCategory
    let style: UIUserInterfaceStyle
    var slotID: String { "bag-\(coffee.id)" }
}

extension Display {
    static func line(_ cell: UICollectionViewListCell, _ line: Line, change: @escaping @MainActor (Int) -> Void) {
        let coffee = line.coffee
        var config = cell.defaultContentConfiguration()
        config.text = coffee.name
        config.secondaryText = "\(line.count) × \(coffee.priceLabel) = \(Coffee.dollars(line.count * coffee.price))"
        config.secondaryTextProperties.numberOfLines = 0
        config.textProperties.numberOfLines = 0
        if !line.typeSize.isAccessibilityCategory {
            config.image = PackArt.image(coffee, size: .init(width: 52, height: 60), traits: cell.traitCollection)
        }
        cell.contentConfiguration = config
        let control = UIStepper()
        control.maximumValue = 999
        control.value = Double(line.count)
        control.isContinuous = false
        control.accessibilityIdentifier = "quantity-\(coffee.id)"
        control.accessibilityLabel = "Quantity, " + coffee.name
        control.accessibilityValue = String(line.count)
        control.addAction(
            UIAction { [weak control] _ in
                guard let control else { return }
                change(Int(control.value) - line.count)
            }, for: .valueChanged)
        cell.accessories = [.customView(configuration: .init(customView: control, placement: .trailing()))]
    }
}
