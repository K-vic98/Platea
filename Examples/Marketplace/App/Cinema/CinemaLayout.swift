// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

import Platea
import UIKit

@MainActor
enum CinemaLayout {
    static func register(in grid: PlateaGridView) throws {
        try grid.registerLayout("screenings", make: Self.screenings)
        try grid.registerBoundary(.header, in: "shorts", view: FilmLabel.self, height: .absolute(64), pinned: true) {
            label, _ in label.display("Short films", header: true)
        }
        try grid.registerBoundary(.footer, in: "shorts", view: FilmLabel.self, height: .absolute(56)) {
            label, section in label.display("\(section.items.count) films", header: false)
        }
        try grid.registerBackground(ScreeningBackground.self, in: "shorts")
        grid.onVisibleItemsChange(in: "featured") { items, offset, environment, reduced in
            let center = offset.x + environment.container.effectiveContentSize.width / 2
            for card in items where card.representedElementCategory == .cell {
                let progress = min(1, abs(card.center.x - center) / max(1, card.bounds.width))
                let scale = 1 - 0.075 * progress
                card.transform = reduced ? .identity : CGAffineTransform(scaleX: scale, y: scale)
                card.alpha = reduced ? 1 : 1 - 0.32 * progress
            }
        }
    }

    static func sections(width: CGFloat, largeText: Bool) -> [GridSection] {
        let height = largeText ? 366 : min(384, max(224, width * 0.77))
        return [
            GridSection(
                id: "featured",
                layout: .rail(
                    width: width, height: height, scrolling: .groupPagingCentered),
                items: Array(Film.films.prefix(3)),
                spacing: GridSpacing(horizontalInset: 0, topInset: 8, bottomInset: 24, itemGap: 6)),
            GridSection(
                id: "shorts", layout: .custom("screenings"), items: Array(Film.films.dropFirst(3)),
                spacing: GridSpacing(horizontalInset: 16, bottomInset: 4, itemGap: 12, rowGap: 12)),
        ]
    }

    private static func screenings(_ context: GridLayoutContext) -> NSCollectionLayoutSection {
        let inset = context.spacing.horizontalInset
        let width = max(1, context.environment.container.effectiveContentSize.width - 2 * inset)
        let largeText = context.environment.traitCollection.preferredContentSizeCategory.isAccessibilityCategory
        let count = largeText || width < 300 ? 1 : (width > 650 ? 3 : 2)
        let height: CGFloat = largeText ? 360 : max(210, min(320, width / CGFloat(count) * 1.24))
        let column = max(1, (width - CGFloat(count - 1) * context.spacing.itemGap) / CGFloat(count))
        let item = NSCollectionLayoutItem(
            layoutSize: .init(widthDimension: .absolute(column), heightDimension: .fractionalHeight(1)))
        let group = NSCollectionLayoutGroup.horizontal(
            layoutSize: .init(widthDimension: .fractionalWidth(1), heightDimension: .absolute(height)),
            subitems: Array(repeating: item, count: count))
        group.interItemSpacing = .fixed(context.spacing.itemGap)
        let section = NSCollectionLayoutSection(group: group)
        section.interGroupSpacing = context.spacing.rowGap
        section.contentInsets = .init(top: 0, leading: inset, bottom: context.spacing.bottomInset, trailing: inset)
        return section
    }
}
