// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

import Platea
import PlateaSwiftUI
import UIKit

@MainActor
enum CatalogGrid {
    enum Action {
        case show(Coffee)
        case sort
        case more
    }

    static func sections(for market: Market) -> [GridSection] {
        let lots = market.displayed.map(Lot.init)
        guard !lots.isEmpty else { return [] }
        return [
            GridSection(id: "order", layout: .list, items: [SortRow(order: market.order)]),
            GridSection(id: "coffee", layout: .fitted(estimatedHeight: 112), items: lots),
        ]
    }

    static func configure(_ grid: PlateaController, send: @escaping PlateaView<Action>.Send) throws {
        grid.collectionView.keyboardDismissMode = .onDrag
        grid.collectionView.allowsFocus = true
        grid.collectionView.selectionFollowsFocus = false
        grid.collectionView.alwaysBounceVertical = true
        try grid.register(SortRow.self, cell: UICollectionViewListCell.self) { cell, row in
            var config = UIListContentConfiguration.valueCell()
            config.text = "Sort by"
            config.secondaryText = row.order.rawValue
            config.image = UIImage(systemName: "arrow.up.arrow.down")
            cell.contentConfiguration = config
            cell.accessibilityTraits.insert(.button)
        } onSelect: { _ in
            send(.sort)
        }
        try grid.registerHosting(Lot.self) { lot in
            CoffeeRow(coffee: lot.coffee)
        } onSelect: { selection in
            send(.show(selection.model.coffee))
        }
        grid.onNearEnd(of: "coffee", within: 3) { _ in send(.more) }
    }
}
