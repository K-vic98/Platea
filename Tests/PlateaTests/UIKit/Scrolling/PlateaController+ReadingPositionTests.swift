// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

#if canImport(UIKit)
    import Testing
    import UIKit
    @testable import Platea

    @MainActor
    extension PlateaControllerTests {
        @Test func longCatalogWhenEarlierSectionArrives() async throws {
            let grid = PlateaController()
            grid.preservesReadingPosition = true
            var cells = Set<ObjectIdentifier>()
            try grid.register(Poster.self, cell: UICollectionViewCell.self) { cell, model in
                cells.insert(ObjectIdentifier(cell))
                cell.accessibilityLabel = model.slotID
            }
            let window = try testWindow(height: 844)
            try await window.showForTesting(grid)
            defer { window.isHidden = true }
            let view = grid.collectionView
            let rails = (0..<8).map { number in
                GridSection(id: "set.\(number)", layout: rail, items: (0..<20).map { Poster("\($0)", $0) })
            }
            let posters = (0..<1_000).map { Poster("\($0)", $0) }
            let bottom = GridSection(id: "catalog", layout: catalog, items: posters)
            try grid.render(rails + [bottom])
            view.layoutIfNeeded()
            for item in stride(from: 0, to: 800, by: 10) {
                view.scrollToItem(at: .init(item: item, section: rails.count), at: .top, animated: false)
                view.layoutIfNeeded()
                await Task.yield()
            }
            #expect(cells.count < 200)
            let oldPath = IndexPath(item: 790, section: rails.count)
            let original = try #require(view.cellForItem(at: oldPath))
            let y = original.frame.minY - view.contentOffset.y
            let extra = GridSection(id: "history", layout: rail, items: [Poster("1")])
            try grid.render([extra] + rails + [bottom])
            let newPath = IndexPath(item: 790, section: rails.count + 1)
            for _ in 0..<50 {
                view.layoutIfNeeded()
                if view.numberOfSections == 10, let frame = view.layoutAttributesForItem(at: newPath)?.frame,
                    abs(frame.minY - view.contentOffset.y - y) < 1
                {
                    break
                }
                try await Task.sleep(for: .milliseconds(10))
            }
            #expect(view.numberOfSections == 10)
            let position = try #require(view.layoutAttributesForItem(at: newPath))
            let shift = position.frame.minY - view.contentOffset.y - y
            #expect(abs(shift) <= 1)
            #expect(view.cellForItem(at: newPath)?.accessibilityLabel == "790")
        }

        @Test("VoiceOver resolves a repeated reading position to its original card and honors Reduce Motion")
        func restoreOriginalCard() async throws {
            let grid = PlateaController()
            let probe = GridSettingsProbe()
            grid.gridView.environment = probe.environment
            grid.preservesReadingPosition = true
            let window = try testWindow(height: 620)
            try await window.showForTesting(grid)
            defer { window.isHidden = true }
            try grid.register(Poster.self, cell: UICollectionViewCell.self) { cell, model in
                cell.accessibilityLabel = model.slotID
            }
            let view = grid.collectionView
            let items = (0..<14).map { Poster(String($0)) }
            try grid.render([
                .init(id: "row", layout: .loopingGrid(columns: 1, height: 90), items: items, spacing: .zero)
            ])
            try await eventually { view.numberOfItems(inSection: 0) > 16 }
            view.layoutIfNeeded()
            let copy = IndexPath(item: 16, section: 0)
            view.scrollToItem(at: copy, at: .top, animated: false)
            view.layoutIfNeeded()
            try #require(view.cellForItem(at: copy)?.accessibilityLabel == "2")
            view.allowsFocus = true
            grid.gridView.rememberFocus(at: copy)
            grid.gridView.collectionView(view, performPrimaryActionForItemAt: copy)
            #expect(grid.gridView.indexPathForPreferredFocusedView(in: view) == copy)
            let before = view.contentOffset.y
            probe.settings.voiceOver = true
            probe.send(UIAccessibility.voiceOverStatusDidChangeNotification)
            try await eventually {
                view.numberOfItems(inSection: 0) == 14 && abs(before - view.contentOffset.y - 14 * 90) < 1
            }
            let original = IndexPath(item: 2, section: 0)
            #expect(grid.gridView.indexPathForPreferredFocusedView(in: view) == original)
            let visible = try #require(grid.visibleCell(in: "row", slotID: "2"))
            #expect(view.indexPath(for: visible) == original)
            grid.canFocusItem = { _, slot in slot != "2" }
            #expect(grid.gridView.indexPathForPreferredFocusedView(in: view) == nil)
            probe.settings.reduceMotion = true
            #expect(grid.scroll(toSection: "row", slotID: "4", animated: true))
            #expect(abs(view.contentOffset.y + view.adjustedContentInset.top - 360) < 1)
        }

        @Test("Replacing every visible placement releases the previous reading anchor")
        func replaceVisibleContent() async throws {
            let grid = PlateaController()
            grid.preservesReadingPosition = true
            try grid.register(Poster.self, cell: UICollectionViewCell.self) { _, _ in }
            let window = try testWindow(height: 450)
            try await window.showForTesting(grid)
            defer { window.isHidden = true }
            let view = grid.collectionView
            let items = (0..<40).map { Poster(String($0)) }
            try grid.render([.init(id: "list", layout: .fullWidth(height: 100), items: items)])
            view.layoutIfNeeded()
            view.contentOffset.y = 1000
            view.layoutIfNeeded()
            #expect(!view.indexPathsForVisibleItems.isEmpty)
            try grid.render([.init(id: "new", layout: .fullWidth(height: 100), items: [Poster("only")])])
            try await eventually { view.numberOfItems(inSection: 0) == 1 }
            #expect(!grid.scroll(toSection: "list"))
            #expect(grid.scroll(toSection: "new", slotID: "only", animated: true))
        }

        @Test("Inserting a section before a visible loop preserves the active card through a resize")
        func insertBeforeLoop() async throws {
            let grid = PlateaController()
            grid.gridView.environment.accessibility = { GridAccessibility() }
            grid.preservesReadingPosition = true
            var taps: [GridSelection<Poster>] = []
            try grid.register(Poster.self, cell: UICollectionViewCell.self) { cell, item in
                cell.accessibilityLabel = item.title
            } onSelect: {
                taps.append($0)
            }
            let window = try testWindow(height: 610)
            try await window.showForTesting(grid)
            defer { window.isHidden = true }
            let view = grid.collectionView
            view.allowsFocus = true
            let head = GridSection(
                id: "header", layout: .fullWidth(height: 55), items: [Poster("head")], spacing: .zero)
            func loop(_ title: String) -> GridSection {
                .init(
                    id: "films", layout: .loopingGrid(columns: 1, height: 100),
                    items: [Poster("a", 1, title), Poster("b")], spacing: .zero)
            }
            try grid.render([loop("Old")])
            let old = IndexPath(item: 2, section: 0)
            try await eventually { view.cellForItem(at: old)?.accessibilityLabel == "Old" }
            view.contentOffset.y = 100
            view.layoutIfNeeded()
            let cell = try #require(view.cellForItem(at: old))
            let count = view.numberOfItems(inSection: 0)
            grid.gridView.rememberFocus(at: old)
            try grid.render([head, loop("Updated")], animated: true)
            let moved = try #require(view.indexPath(for: cell))
            #expect(moved == IndexPath(item: 2, section: 1))
            #expect(grid.gridView.indexPathForPreferredFocusedView(in: view) == moved)
            grid.gridView.collectionView(view, performPrimaryActionForItemAt: moved)
            #expect(taps.map(\.sectionID) == ["films"])
            #expect(taps.map(\.sectionIndex) == [1])
            #expect(taps.map(\.itemIndex) == [0])
            #expect(taps.map { $0.model.title } == ["Updated"])
            let offset = view.contentOffset.y
            window.frame.size.height = 830
            window.layoutIfNeeded()
            try await eventually { view.numberOfItems(inSection: 1) > count }
            #expect(abs(view.contentOffset.y - offset) < 1)
            #expect(view.cellForItem(at: moved)?.accessibilityLabel == "Updated")
            #expect(view.layoutAttributesForItem(at: moved)?.size.height == 100)
            #expect(view.layoutAttributesForItem(at: .init(item: 0, section: 0))?.size.height == 55)
        }
    }
#endif
