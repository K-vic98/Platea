// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

import Platea
import PlateaSwiftUI
import SwiftUI
import UIKit

@MainActor
enum TVCatalog {
    static func sections(_ catalog: [Coffee]) -> [GridSection] {
        let groups: [Selection] = [.filter, .espresso, .decaf]
        return groups.flatMap { group -> [GridSection] in
            let products = catalog.filter { $0.brew == group }.map(Lot.init)
            guard !products.isEmpty else { return [] }
            return [
                GridSection(
                    id: "title-\(group.rawValue)", layout: .fitted(estimatedHeight: 70),
                    items: [ShelfHeading(title: group.rawValue)],
                    spacing: GridSpacing(horizontalInset: 32, bottomInset: 0)),
                GridSection(
                    id: group.rawValue, layout: .rail(width: 410, height: 360), items: products,
                    spacing: GridSpacing(horizontalInset: 32, topInset: 16, bottomInset: 40, itemGap: 32)),
            ]
        }
    }

    static func configure(_ grid: PlateaController) throws {
        grid.canFocusItem = { _, slot in slot != "heading" }
        try grid.registerHosting(ShelfHeading.self) { header in
            Text(header.title).font(.title2.bold()).frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityAddTraits(.isHeader)
        }
        try grid.register(Lot.self, cell: UICollectionViewCell.self) { cell, product in
            let coffee = product.coffee
            cell.isAccessibilityElement = true
            cell.accessibilityLabel = [coffee.name, coffee.roaster, coffee.notes, coffee.priceLabel].joined(
                separator: ", ")
            cell.accessibilityTraits = .button
            cell.accessibilityIdentifier = "lot-\(product.slotID)"
            cell.configurationUpdateHandler = { cell, state in
                let art = PackArt.image(coffee, size: CGSize(width: 410, height: 240), traits: cell.traitCollection)
                cell.contentConfiguration = UIHostingConfiguration {
                    TVCoffeeCard(coffee: coffee, art: art, isFocused: state.isFocused)
                }.margins(.all, 0)
            }
            cell.setNeedsUpdateConfiguration()
        } onSelect: { [weak grid] selection in
            let coffee = selection.model.coffee
            let detail = UIAlertController(
                title: coffee.name,
                message: "\(coffee.info)  ·  \(coffee.priceLabel)\n\(coffee.notes)\n\n\(coffee.recipe)",
                preferredStyle: .alert)
            detail.addAction(UIAlertAction(title: "Done", style: .cancel))
            grid?.present(detail, animated: !UIAccessibility.isReduceMotionEnabled)
        }
    }
}
