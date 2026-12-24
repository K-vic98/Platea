// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

#if canImport(UIKit)
    import Testing
    import UIKit
    @testable import Platea

    @MainActor
    extension PlateaControllerTests {
        @Test("Apply an off-main snapshot, reject duplicate registrations and keep the last valid screen")
        func preparedSnapshot() async throws {
            let grid = PlateaController()
            try grid.register(Poster.self, cell: UICollectionViewCell.self) { cell, model in
                cell.accessibilityLabel = model.title
            }
            let name = String(reflecting: Poster.self)
            #expect(throws: GridError.alreadyRegistered(name)) {
                try grid.register(Poster.self, cell: UICollectionViewCell.self) { _, _ in }
            }
            let spacing = GridSpacing(horizontalInset: 20, topInset: 12, bottomInset: 4, itemGap: 12, rowGap: 10)
            let plan = try await SnapshotBuilder().build([
                .init(id: "a", layout: catalog, items: [Poster("a"), Poster("b")], spacing: spacing)
            ])
            let window = try testWindow(height: 844)
            try await window.showForTesting(grid)
            defer { window.isHidden = true }
            try grid.render(plan)
            let view = grid.collectionView
            view.layoutIfNeeded()
            let path = IndexPath(item: 0, section: 0)
            let first = try #require(view.layoutAttributesForItem(at: path))
            #expect(abs(first.frame.minX - 20) < 1)
            #expect(abs(first.frame.minY - 12) < 1)
            let expectedWidth = try #require(catalog.itemWidth(in: view.bounds.width, regular: false, spacing: spacing))
            #expect(abs(first.size.width - expectedWidth) < 1)
            let bad = try GridSnapshot([.init(id: "b", layout: .list, items: [Banner(slotID: "b")])])
            #expect(throws: GridError.unregistered(String(reflecting: Banner.self))) { try grid.render(bad) }
            #expect(view.numberOfItems(inSection: 0) == 2)
            #expect(view.cellForItem(at: path)?.accessibilityLabel == "First")
        }

        @Test("A display callback validates renders immediately and applies only the latest screen after returning")
        func renderDuringDisplay() async throws {
            let grid = PlateaController()
            try grid.register(Poster.self, cell: UICollectionViewCell.self) { cell, item in
                cell.accessibilityLabel = item.slotID
            }
            let window = try testWindow(height: 640)
            try await window.showForTesting(grid)
            defer { window.isHidden = true }
            let view = grid.collectionView
            let path = IndexPath(item: 0, section: 0)
            let first = GridSection(id: "first", layout: catalog, items: [Poster("one")])
            let next = GridSection(id: "next", layout: catalog, items: [Poster("two")])
            try grid.render([first])
            try await eventually { view.cellForItem(at: path)?.accessibilityLabel == "one" }
            let cell = try #require(view.cellForItem(at: path))
            var called = false
            grid.willDisplayItem = { [weak grid] _, _, _ in
                guard let grid else { return }
                grid.willDisplayItem = nil
                called = true
                do {
                    try grid.render([first, next])
                    try grid.render([next])
                } catch { Issue.record(error) }
                #expect(throws: GridError.duplicateSection("next")) { try grid.render([next, next]) }
                #expect(view.numberOfSections == 1)
                #expect(view.cellForItem(at: path)?.accessibilityLabel == "one")
                #expect(grid.scroll(toSection: "next", animated: false))
            }
            // Drive the delegate directly so a premature apply can be observed without nesting UIKit layout.
            grid.gridView.collectionView(view, willDisplay: cell, forItemAt: path)
            #expect(called)
            #expect(view.cellForItem(at: path)?.accessibilityLabel == "one")
            try await eventually { view.cellForItem(at: path)?.accessibilityLabel == "two" }
        }

        @Test func mixedScreenUsesLatestUpdateAndCorrectSectionForTaps() async throws {
            let grid = PlateaController()
            var taps: [String] = []
            try grid.register(Poster.self, cell: UICollectionViewCell.self) { cell, poster in
                cell.accessibilityLabel = poster.title
            } onSelect: { selection in
                taps.append(selection.sectionID)
            }
            try grid.register(Banner.self, cell: UICollectionViewCell.self) { cell, _ in
                cell.accessibilityLabel = "Banner"
            }
            let window = try testWindow(height: 844)
            try await window.showForTesting(grid)
            defer { window.isHidden = true }
            let hero = GridSection(id: "hero", layout: .fullWidth(height: 110), items: [Banner(slotID: "hero")])
            let row = GridSection(id: "recommended", layout: rail, items: [Poster("42"), Poster("24", 24)])
            let projects = GridSection(id: "films", layout: catalog, items: [Poster("42")])
            let view = grid.collectionView
            try grid.render([hero, row, projects])
            view.layoutIfNeeded()
            #expect(view.numberOfSections == 3)
            #expect(view.numberOfItems(inSection: 1) == 2)
            grid.gridView.collectionView(view, performPrimaryActionForItemAt: IndexPath(item: 0, section: 1))
            grid.gridView.collectionView(view, performPrimaryActionForItemAt: IndexPath(item: 0, section: 2))
            #expect(taps == ["recommended", "films"])

            try grid.render([hero, projects], animated: true)
            try grid.render([projects])
            try grid.render([projects, row, hero])
            let path = IndexPath(item: 0, section: 0)
            for _ in 0..<150 {
                view.layoutIfNeeded()
                if view.numberOfSections == 3, view.cellForItem(at: path)?.accessibilityLabel == "First" { break }
                try await Task.sleep(for: .milliseconds(10))
            }
            #expect(view.numberOfSections == 3)
            #expect(view.cellForItem(at: path)?.accessibilityLabel == "First")
            grid.gridView.collectionView(view, performPrimaryActionForItemAt: path)
            #expect(taps.last == "films")
        }
    }
#endif
