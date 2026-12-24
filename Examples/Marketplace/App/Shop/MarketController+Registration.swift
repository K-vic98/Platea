// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

import Platea
import UIKit

extension MarketController {
    func registerComponents(in grid: PlateaController) throws {
        try grid.register(Placeholder.self, cell: UICollectionViewCell.self, configure: Display.placeholder)
        try grid.registerCoffee { [weak self] in self?.showDetail($0) }
        try grid.register(Line.self, cell: UICollectionViewListCell.self) { [weak self] cell, line in
            Display.line(cell, line) { [weak self] delta in self?.adjust(line.coffee, by: delta) }
        } onSelect: { [weak self] selection in
            self?.showDetail(selection.model.coffee)
        }
        try grid.register(Notice.self, cell: UICollectionViewCell.self, configure: Display.notice) {
            [weak self] selection in
            switch selection.model.action {
            case .retry: self?.load(.retry)
            case .more: self?.load(.nearEnd)
            case .shop: self?.resetShop()
            case .finish: self?.confirm()
            }
        }
        grid.prefetch(Card.self) { [weak self] _, card in
            guard let self, !Task.isCancelled else { return }
            _ = PackArt.image(card.coffee, size: card.imageSize, traits: traitCollection)
        }
        grid.onNearEnd(of: "catalog", within: 3) { [weak self] _ in
            self?.load(.nearEnd)
        }
    }
}
