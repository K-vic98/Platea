// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

#if canImport(UIKit)
    import Testing
    import UIKit
    @testable import Platea

    @MainActor
    extension PlateaControllerTests {
        @Test("The same poster section switches from one to two to three columns and back")
        func responsivePosters() async throws {
            let grid = PlateaController()
            try grid.register(Poster.self, cell: UICollectionViewCell.self) { _, _ in }
            let window = try testWindow(height: 850)
            try await window.showForTesting(grid)
            defer { window.isHidden = true }
            let view = grid.collectionView
            view.contentInsetAdjustmentBehavior = .never
            view.autoresizingMask = []
            let layout = GridLayout.posters(compact: 1, regular: 2, landscape: 3, aspectRatio: 1.3)
            let spacing = GridSpacing(horizontalInset: 16, topInset: 16, bottomInset: 40, itemGap: 16, rowGap: 16)
            let items = (0..<6).map { Poster(String($0)) }
            try grid.render([.init(id: "posters", layout: layout, items: items, spacing: spacing)])

            func check(_ size: UIUserInterfaceSizeClass, height: CGFloat, columns: Int) async throws {
                grid.traitOverrides.horizontalSizeClass = size
                view.frame = CGRect(x: 0, y: 0, width: 844, height: height)
                view.layoutIfNeeded()
                let width = (844 - 32 - CGFloat(columns - 1) * 16) / CGFloat(columns)

                try await eventually {
                    guard let left = view.layoutAttributesForItem(at: .init(item: 0, section: 0))?.frame,
                        let right = view.layoutAttributesForItem(at: .init(item: columns - 1, section: 0))?.frame,
                        let below = view.layoutAttributesForItem(at: .init(item: columns, section: 0))?.frame
                    else { return false }

                    return abs(left.width - width) < 1 && abs(left.height - width / 1.3) < 1
                        && abs(left.minX - 16) < 1 && abs(left.minY - 16) < 1
                        && abs(right.maxX - 828) < 1 && abs(right.minY - left.minY) < 1
                        && abs(below.minY - left.maxY - 16) < 1
                }
            }

            try await check(.compact, height: 390, columns: 1)
            try await check(.regular, height: 920, columns: 2)
            try await check(.regular, height: 600, columns: 3)
            try await check(.regular, height: 844, columns: 2)
        }

        @Test("Height-only changes update poster columns and custom groups even with automatic top insets")
        func heightOnlyResize() async throws {
            let grid = PlateaController()
            grid.traitOverrides.horizontalSizeClass = .regular
            grid.additionalSafeAreaInsets.top = 96
            let window = try testWindow(height: 930)
            window.frame.size.width = 720
            try await window.showForTesting(grid)
            defer { window.isHidden = true }
            let view = grid.collectionView
            view.autoresizingMask = []
            view.frame = CGRect(x: 0, y: 0, width: 720, height: 900)
            try grid.register(Poster.self, cell: UICollectionViewCell.self) { _, _ in }
            let header = try grid.registerLayout("relative") { context in
                let height = context.environment.container.effectiveContentSize.height / 10
                let size = NSCollectionLayoutSize(
                    widthDimension: .fractionalWidth(1), heightDimension: .absolute(height))
                return NSCollectionLayoutSection(
                    group: .vertical(layoutSize: size, subitems: [.init(layoutSize: size)]))
            }
            let posters = GridLayout.posters(compact: 1, regular: 2, landscape: 3, aspectRatio: 1.5)
            try grid.render([
                .init(id: "header", layout: header, items: [Poster("h")], spacing: .zero),
                .init(id: "cards", layout: posters, items: (0..<6).map { Poster(String($0)) }, spacing: .zero),
            ])

            func check(height: CGFloat, columns: Int) async throws {
                view.frame.size.height = height
                view.layoutIfNeeded()
                try await eventually {
                    guard let header = view.layoutAttributesForItem(at: .init(item: 0, section: 0)),
                        let card = view.layoutAttributesForItem(at: .init(item: 0, section: 1))
                    else { return false }
                    return abs(header.frame.height - height / 10) < 1
                        && abs(card.frame.width - 720 / CGFloat(columns)) < 1
                }
            }

            try await check(height: 900, columns: 2)
            try await check(height: 750, columns: 2)
            try await check(height: 680, columns: 3)
            try await check(height: 620, columns: 3)
            try await check(height: 750, columns: 2)
            grid.traitOverrides.horizontalSizeClass = .compact
            try await check(height: 750, columns: 1)
        }
    }
#endif
