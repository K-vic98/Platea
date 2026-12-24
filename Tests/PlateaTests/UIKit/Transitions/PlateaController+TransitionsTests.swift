// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

#if canImport(UIKit)
    import Testing
    import UIKit
    @testable import Platea

    @MainActor
    extension PlateaControllerTests {
        @Test("A source follows its placement through reordering and disappears on removal or reuse")
        func resolveTransition() async throws {
            let grid = PlateaController()
            let window = try testWindow(height: 620)
            try await window.showForTesting(grid)
            defer { window.isHidden = true }
            try grid.register(Poster.self, cell: ArtworkCell.self) { cell, model in
                cell.gridTransitionSource = cell.contentView
                cell.accessibilityLabel = model.slotID
            }
            let tail = (0..<25).map { Poster(String($0)) }
            func show(_ first: [Poster]) throws {
                try grid.render([GridSection(id: "films", layout: .fullWidth(height: 90), items: first + tail)])
                grid.collectionView.layoutIfNeeded()
            }
            func source() -> UIView? { grid.transitionSource(in: "films", slotID: "a") }
            try show([Poster("a")])
            try await eventually { source() != nil }
            let cell = try #require(grid.visibleCell(in: "films", slotID: "a") as? ArtworkCell)
            #expect(source() === cell.contentView)
            #expect(grid.transitionSource(in: "other", slotID: "a") == nil)
            #expect(grid.transitionSource(in: "films", slotID: "24") == nil)
            cell.gridTransitionSource = UIView()
            #expect(source() == nil)
            cell.gridTransitionSource = cell.contentView
            grid.gridView.collectionView(grid.collectionView, performPrimaryActionForItemAt: .init(item: 0, section: 0))
            try show([Poster("new"), Poster("a")])
            try await eventually { (source()?.superview as? ArtworkCell)?.accessibilityLabel == "a" }
            try show([])
            try await eventually { source() == nil }
        }

        @Test("Artwork must be visible inside its cell and the collection viewport")
        func transitionArtwork() async throws {
            let grid = PlateaController()
            let window = try testWindow(height: 620)
            try await window.showForTesting(grid)
            defer { window.isHidden = true }
            try grid.register(Poster.self, cell: ArtworkCell.self) { _, _ in }
            try grid.render([
                GridSection(id: "films", layout: .fullWidth(height: 160), items: (0..<10).map { Poster(String($0)) })
            ])
            func source() -> UIView? { grid.transitionSource(in: "films", slotID: "0") }
            try await eventually { grid.visibleCell(in: "films", slotID: "0") != nil }
            let cell = try #require(grid.visibleCell(in: "films", slotID: "0") as? ArtworkCell)
            #expect(source() == nil)
            let wrapper = UIView(frame: CGRect(x: 0, y: 0, width: 80, height: 40))
            wrapper.clipsToBounds = true
            cell.contentView.addSubview(wrapper)
            let artwork = UIImageView()
            wrapper.addSubview(artwork)
            cell.gridTransitionSource = artwork
            #expect(source() == nil)
            artwork.frame = wrapper.bounds
            #expect(source() === artwork)
            for view in [artwork, wrapper] {
                view.isHidden = true
                #expect(source() == nil)
                view.isHidden = false
                view.alpha = 0
                #expect(source() == nil)
                view.alpha = 1
            }
            artwork.frame.origin.x = wrapper.bounds.width
            #expect(source() == nil)
            artwork.frame.origin.x -= 1
            #expect(source() === artwork)
            artwork.frame = wrapper.bounds
            let view = grid.collectionView
            view.contentOffset.y = cell.frame.minY + 60
            view.layoutIfNeeded()
            #expect(grid.visibleCell(in: "films", slotID: "0") === cell)
            #expect(source() == nil)
        }

        @Test("A nested rail resolves the selected duplicate again after reconfiguration")
        func nestedTransition() throws {
            let cards = [Poster("one"), Poster("two")]
            let row = GridLoopingRailCell(frame: CGRect(x: 0, y: 0, width: 350, height: 100))
            let registration = UICollectionView.CellRegistration<ArtworkCell, Poster> { cell, _, model in
                cell.gridTransitionSource = cell.contentView
                cell.accessibilityLabel = model.slotID
            }
            var selected = ""
            row.configure(items: cards, width: 72, spacing: .zero, repetition: .forward, registration: registration) {
                model in
                selected = model.slotID
            }
            row.layoutIfNeeded()
            let view = try #require(row.contentView.subviews.compactMap { $0 as? UICollectionView }.first)
            let path = IndexPath(item: 0, section: 0)
            let first = try #require(view.cellForItem(at: path))
            #expect(row.transitionSource(for: "one") !== first.contentView)
            view.delegate?.collectionView?(view, performPrimaryActionForItemAt: path)
            #expect(selected == "one")
            #expect(row.transitionSource(for: "one") === first.contentView)
            row.configure(items: [cards[1]], width: 72, spacing: .zero, registration: registration) { _ in }
            #expect(row.transitionSource(for: "one") == nil)
        }

        @Test("An activated physical copy wins over the nearest visible replica")
        func repeatedTransition() async throws {
            let grid = PlateaController()
            let window = try testWindow(height: 700)
            try await window.showForTesting(grid)
            defer { window.isHidden = true }
            try grid.register(Poster.self, cell: UICollectionViewCell.self) { _, _ in }
            try grid.render([
                GridSection(
                    id: "loop", layout: .loopingGrid(columns: 1, height: 75), items: [Poster("a"), Poster("b")])
            ])
            let view = grid.collectionView
            let path = IndexPath(item: 2, section: 0)
            try await eventually { view.indexPathsForVisibleItems.contains(path) }
            let target = try #require(view.cellForItem(at: path))
            #expect(grid.transitionSource(in: "loop", slotID: "a") != nil)
            grid.gridView.collectionView(view, performPrimaryActionForItemAt: path)
            #expect(grid.transitionSource(in: "loop", slotID: "a") === target)
            target.isHidden = true
            let fallback = try #require(grid.transitionSource(in: "loop", slotID: "a"))
            #expect(fallback !== target)
            target.isHidden = false
            #expect(grid.transitionSource(in: "loop", slotID: "a") === target)
        }
    }
#endif
