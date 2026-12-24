// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

#if canImport(UIKit)
    import SwiftUI
    import Testing
    import UIKit
    @testable import Platea

    @MainActor
    extension PlateaControllerTests {
        @Test("Poster layout keeps a valid row when insets consume the entire width")
        func narrowLayout() throws {
            let model = GridSection(
                id: "posters", layout: .posters(compact: 2, regular: 3, aspectRatio: 0.7),
                items: [Poster("one")], spacing: GridSpacing(horizontalInset: 16))
            let section = try #require(model.makeLayout(in: NarrowLayout()))
            #expect(section.contentInsets.leading == 16)
            #expect(section.contentInsets.trailing == 16)
        }

        @Test("Poster height stays bounded and invalid geometry preserves the active snapshot")
        func posterHeightLimit() async throws {
            let grid = PlateaController()
            try grid.register(Poster.self, cell: UICollectionViewCell.self) { _, _ in }
            let host = try testWindow(height: 600)
            try await host.showForTesting(grid)
            defer { host.isHidden = true }
            func show(_ ratio: CGFloat) throws {
                try grid.render([
                    .init(
                        id: "posters", layout: .posters(compact: 1, regular: 1, aspectRatio: ratio),
                        items: [Poster("one")])
                ])
            }
            let view = grid.collectionView
            let first = IndexPath(item: 0, section: 0)
            try show(0.000001)
            view.layoutIfNeeded()
            let attributes = try #require(view.layoutAttributesForItem(at: first))
            #expect(attributes.size.height == 1_000_000)
            #expect(throws: GridError.invalidLayout("posters")) { try show(.leastNormalMagnitude) }
            #expect(view.numberOfItems(inSection: 0) == 1)
            #expect(view.layoutAttributesForItem(at: first)?.size.height == attributes.size.height)
            try show(1_000_000)
            try await eventually { view.layoutAttributesForItem(at: first)?.size.height == 1 }
        }

        @Test("Measure a self-sizing widget and resize posters when the width changes")
        func homeWidgetAndAdaptiveCatalog() async throws {
            let grid = PlateaController()
            try grid.register(Banner.self, cell: UICollectionViewCell.self) { cell, _ in
                cell.contentConfiguration = UIHostingConfiguration {
                    Color.blue.frame(height: 127)
                }.margins(.all, 0)
            }
            try grid.register(Poster.self, cell: UICollectionViewCell.self) { cell, item in
                cell.accessibilityLabel = item.title
            }
            let window = try testWindow(height: 844)
            try await window.showForTesting(grid)
            defer { window.isHidden = true }
            let view = grid.collectionView
            let ratio = CGFloat(116) / 164
            try grid.render([
                .init(id: "slider", layout: .fitted(estimatedHeight: 340), items: [Banner(slotID: "featured")]),
                .init(
                    id: "catalog", layout: .posters(compact: 2, regular: 6, aspectRatio: ratio),
                    items: [Poster("1"), Poster("2")]),
            ])
            for width: CGFloat in [390, 430] {
                view.frame.size.width = width
                view.layoutIfNeeded()
                await Task.yield()
                view.layoutIfNeeded()
                let header = try #require(view.layoutAttributesForItem(at: .init(item: 0, section: 0)))
                let left = try #require(view.layoutAttributesForItem(at: .init(item: 0, section: 1)))
                let right = try #require(view.layoutAttributesForItem(at: .init(item: 1, section: 1)))
                #expect(abs(header.size.height - 127) < 1)
                #expect(abs(left.frame.minY - header.frame.maxY) < 1)
                #expect(abs(left.size.height * ratio - left.size.width) < 1)
                #expect(abs(right.frame.minX - left.frame.maxX - 8) < 1)
                #expect(abs(right.frame.maxX - view.bounds.width + 16) < 1)
            }
        }

        @Test("Combine a native list and a horizontal rail in one collection")
        func listAndRail() async throws {
            let grid = PlateaController()
            try grid.register(Poster.self, cell: UICollectionViewListCell.self) { cell, model in
                var config = cell.defaultContentConfiguration()
                config.text = model.title
                cell.contentConfiguration = config
            }
            let window = try testWindow(height: 844)
            try await window.showForTesting(grid)
            defer { window.isHidden = true }
            try grid.render([
                .init(id: "set", layout: rail, items: [Poster("1")]),
                .init(id: "list", layout: .list, items: [Poster("2"), Poster("3")]),
            ])
            let view = grid.collectionView
            view.layoutIfNeeded()
            let row = try #require(view.cellForItem(at: .init(item: 1, section: 1)))
            #expect(row is UICollectionViewListCell)
            #expect(row.bounds.width > 300)
        }
    }
#endif
