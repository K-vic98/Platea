// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

#if canImport(UIKit)
    import Testing
    import UIKit
    @testable import Platea

    @MainActor
    extension PlateaControllerTests {
        @Test("An oversized period shows every original once, then resumes looping when it fits")
        func oversizedLoop() async throws {
            let grid = PlateaController()
            var selections: [Int] = []
            var requests = 0
            try grid.register(Poster.self, cell: UICollectionViewCell.self) { cell, item in
                cell.accessibilityLabel = item.slotID
            } onSelect: { selection in
                #expect(selection.slotID == String(selection.itemIndex))
                selections.append(selection.itemIndex)
            }
            grid.onNearEnd(of: "catalog", within: 1) { _ in requests += 1 }
            let host = try testWindow(height: 600)
            try await host.showForTesting(grid)
            defer { host.isHidden = true }
            let view = grid.collectionView
            // 3,500 cards fill whole rows. One more makes the period seven times longer.
            let cards = (0...3500).map { Poster(String($0)) }
            func display(_ count: Int) throws {
                try grid.render([
                    .init(
                        id: "catalog", layout: .loopingGrid(columns: 7, height: 80),
                        items: Array(cards.prefix(count)), spacing: .zero)
                ])
            }
            try display(3500)
            try await waitUntil { view.numberOfSections == 1 && view.numberOfItems(inSection: 0) > 3501 }
            try display(3501)
            try await waitUntil { view.numberOfItems(inSection: 0) == 3501 }
            let last = IndexPath(item: 3500, section: 0)
            view.scrollToItem(at: last, at: .bottom, animated: false)
            view.layoutIfNeeded()
            try await waitUntil { view.cellForItem(at: last)?.accessibilityLabel == "3500" }
            grid.gridView.collectionView(view, prefetchItemsAt: [last])
            grid.gridView.collectionView(view, performPrimaryActionForItemAt: last)
            try display(3500)
            try await waitUntil { view.numberOfItems(inSection: 0) > 3501 }
            grid.gridView.collectionView(view, performPrimaryActionForItemAt: last)
            #expect(selections == [3500, 0])
            #expect(requests == 0)
        }

        @Test("A five-card loop keeps both columns aligned, routes taps and scrolls back to the heading")
        func loopingGrid() async throws {
            let grid = PlateaController()
            var selected = ""
            try grid.register(Poster.self, cell: UICollectionViewCell.self) { cell, item in
                cell.accessibilityLabel = item.title
            } onSelect: { selection in
                #expect(selection.sectionID == "catalog")
                #expect(selection.sectionIndex == 1)
                #expect(selection.itemIndex == 2)
                #expect(selection.slotID == "2")
                selected = selection.model.title
            }
            let host = try testWindow(height: 600)
            try await host.showForTesting(grid)
            defer { host.isHidden = true }
            let head = GridSection(id: "header", layout: .fullWidth(height: 140), items: [Poster("title")])
            var cards = (0..<5).map { Poster(String($0), $0, "Item \($0)") }
            func display() throws {
                try grid.render([
                    head,
                    .init(
                        id: "catalog", layout: .loopingGrid(columns: 2, height: 100),
                        items: cards, spacing: .zero),
                ])
            }
            try display()
            let view = grid.collectionView
            try await waitUntil { view.numberOfSections == 2 && view.numberOfItems(inSection: 1) > 5 }
            view.layoutIfNeeded()
            let count = view.numberOfItems(inSection: 1)
            let first = try #require(view.layoutAttributesForItem(at: .init(item: 0, section: 1)))
            var crossings = 0
            var last = view.contentOffset.y
            for _ in 0..<200 {
                let target = last + 97.5
                view.contentOffset.y = target
                view.layoutIfNeeded()
                let moved = target - view.contentOffset.y
                if moved > 1 {
                    crossings += 1
                    let drift = abs(moved - (moved / 500).rounded() * 500)
                    #expect(drift <= 1 / view.traitCollection.displayScale, "Displacement \(moved) pt")
                    #expect(view.contentOffset.y > first.frame.minY)
                }
                last = view.contentOffset.y
            }
            #expect(crossings >= 2)
            #expect(view.numberOfItems(inSection: 1) == count)
            let copy = IndexPath(item: 12, section: 1)
            grid.gridView.collectionView(view, performPrimaryActionForItemAt: copy)
            #expect(selected == "Item 2")
            cards[2].title = "Updated"
            try display()
            grid.gridView.collectionView(view, performPrimaryActionForItemAt: copy)
            #expect(selected == "Updated")
            #expect(grid.scroll(toSection: "header", animated: false))
            try await waitUntil { view.contentOffset.y < 1 }
            try grid.render([head, .init(id: "catalog", layout: .list, items: cards)])
            try await waitUntil { view.numberOfItems(inSection: 1) == 5 }
        }

        @Test("A running grid changes between finite and repeated content without another submission")
        func switchGridMode() async throws {
            let grid = PlateaController()
            let probe = GridSettingsProbe()
            grid.gridView.environment = probe.environment
            let window = try testWindow(height: 640)
            try await window.showForTesting(grid)
            defer { window.isHidden = true }
            try grid.register(Poster.self, cell: UICollectionViewCell.self) { _, _ in }
            let view = grid.collectionView
            let items = [Poster("a"), Poster("b"), Poster("c")]
            try grid.render([.init(id: "row", layout: .loopingGrid(columns: 1, height: 90), items: items)])
            try await eventually { view.numberOfItems(inSection: 0) > 3 }
            probe.settings.voiceOver = true
            probe.send(UIAccessibility.voiceOverStatusDidChangeNotification)
            try await eventually { view.numberOfItems(inSection: 0) == 3 }
            probe.settings.voiceOver = false
            probe.send(UIAccessibility.voiceOverStatusDidChangeNotification)
            try await eventually { view.numberOfItems(inSection: 0) > 3 }
        }
    }
#endif
