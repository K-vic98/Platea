// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

import Platea
import UIKit

extension PlateaController {
    func registerCoffee(onSelect: @escaping @MainActor (Coffee) -> Void) throws {
        try register(Card.self, cell: UICollectionViewCell.self, configure: Display.card) { selection in
            onSelect(selection.model.coffee)
        }
        try register(Row.self, cell: UICollectionViewListCell.self, configure: Display.row) { selection in
            onSelect(selection.model.card.coffee)
        }
    }
}
