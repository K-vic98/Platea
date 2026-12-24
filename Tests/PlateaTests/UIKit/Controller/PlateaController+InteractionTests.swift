// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

#if canImport(UIKit)
    import Testing
    import UIKit
    @testable import Platea

    @MainActor
    extension PlateaControllerTests {
        @Test("Resolve focus eligibility against the current slot after diffable inserts a new item")
        func focusEligibility() async throws {
            let grid = PlateaController()
            try grid.register(Poster.self, cell: UICollectionViewCell.self) { _, _ in }
            let view = grid.collectionView
            let first = IndexPath(item: 0, section: 0)
            let second = IndexPath(item: 1, section: 0)
            view.allowsFocus = true
            try grid.render([.init(id: "shelf", layout: catalog, items: [Poster("a")])])
            #expect(grid.gridView.collectionView(view, canFocusItemAt: first))
            grid.canFocusItem = { section, slot in section == "shelf" && slot == "a" }
            #expect(grid.gridView.collectionView(view, canFocusItemAt: first))
            try grid.render([.init(id: "shelf", layout: catalog, items: [Poster("loading"), Poster("a")])])
            for _ in 0..<50 where view.numberOfItems(inSection: 0) < 2 { try await Task.sleep(for: .milliseconds(10)) }
            #expect(!grid.gridView.collectionView(view, canFocusItemAt: first))
            #expect(grid.gridView.collectionView(view, canFocusItemAt: second))
        }

        @Test("Focus respects collection settings, including editing, and activation fires only once")
        func focusAndActivation() throws {
            let grid = PlateaController()
            var events: [String] = []
            try grid.register(Poster.self, cell: UICollectionViewCell.self) { _, _ in
            } onSelect: { selection in
                events.append(selection.sectionID + "/" + selection.slotID)
            }
            try grid.render([.init(id: "latest", layout: catalog, items: [Poster("a")])])
            let view = grid.collectionView
            let path = IndexPath(item: 0, section: 0)
            grid.canFocusItem = { _, _ in true }
            view.allowsFocus = false
            #expect(!grid.gridView.collectionView(view, canFocusItemAt: path))
            view.allowsFocus = true
            view.isEditing = true
            view.allowsFocusDuringEditing = false
            #expect(!grid.gridView.collectionView(view, canFocusItemAt: path))
            view.allowsFocusDuringEditing = true
            #expect(grid.gridView.collectionView(view, canFocusItemAt: path))
            view.isEditing = false
            view.selectionFollowsFocus = true
            grid.gridView.collectionView(view, didSelectItemAt: path)
            #expect(events.isEmpty)
            grid.gridView.collectionView(view, performPrimaryActionForItemAt: path)
            #expect(events == ["latest/a"])
        }

        @Test("Focus belongs to the slot, survives insertions and ignores actions for removed indices")
        func focusAfterInsert() async throws {
            let grid = PlateaController()
            let view = grid.collectionView
            view.allowsFocus = true
            let first = IndexPath(item: 0, section: 0)
            let second = IndexPath(item: 1, section: 0)
            try grid.register(Poster.self, cell: UICollectionViewCell.self) { _, _ in }
            func render(_ ids: [String]) throws {
                try grid.render([.init(id: "list", layout: .list, items: ids.map { Poster($0) })])
            }
            try render(["current"])
            // The iOS simulator can run without keyboard focus. BeansTV exercises UIKit's delegate.
            grid.gridView.rememberFocus(at: nil)
            #expect(grid.gridView.indexPathForPreferredFocusedView(in: view) == nil)
            grid.gridView.rememberFocus(at: first)
            #expect(grid.gridView.indexPathForPreferredFocusedView(in: view) == first)
            try render(["new", "current"])
            try await eventually { grid.gridView.indexPathForPreferredFocusedView(in: view) == second }
            grid.gridView.collectionView(view, performPrimaryActionForItemAt: second)
            try render(["new"])
            try await eventually { view.numberOfItems(inSection: 0) == 1 }
            #expect(grid.gridView.indexPathForPreferredFocusedView(in: view) == nil)
            var callbacks = 0
            grid.prefetch(Poster.self) { _, _ in callbacks += 1 }
            grid.gridView.collectionView(view, prefetchItemsAt: [second])
            grid.gridView.collectionView(view, performPrimaryActionForItemAt: second)
            await Task.yield()
            #expect(callbacks == 0)
        }
    }
#endif
