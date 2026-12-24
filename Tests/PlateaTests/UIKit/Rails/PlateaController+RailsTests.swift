// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

#if canImport(UIKit)
    import Platea
    import Testing
    import UIKit

    @MainActor
    extension PlateaControllerTests {
        @Test("Restore two independent leading cards through insertion, a retry, rotation and a new controller")
        func restoreTwoRails() async throws {
            let grid = PlateaController()
            grid.preservesRailPositions = true
            let host = try await window(for: grid)
            defer { host.isHidden = true }
            let rows = (0..<20).map { Poster(String($0)) }
            let first = GridSection(id: "first", layout: rail, items: rows)
            let second = GridSection(
                id: "second", layout: .rail(width: 128, height: 190, scrolling: .groupPaging), items: rows)
            let tail = GridSection(id: "tail", layout: .fullWidth(height: 76), items: rows)
            try grid.render([first, second, tail])
            let view = grid.collectionView
            try await waitUntil { view.cellForItem(at: .init(item: 0, section: 1)) != nil }
            let y = view.contentOffset.y
            view.scrollToItem(at: .init(item: 7, section: 0), at: .left, animated: false)
            view.scrollToItem(at: .init(item: 4, section: 1), at: .left, animated: false)
            func leading(_ view: UICollectionView, _ section: Int, _ item: Int) -> Bool {
                guard let cell = view.cellForItem(at: .init(item: item, section: section)) else { return false }
                return abs(cell.convert(cell.bounds, to: view).minX - 16) < 1
            }
            try await waitUntil { grid.railPositions["first"] == "7" && grid.railPositions["second"] == "4" }
            let inserted = GridSection(id: "first", layout: rail, items: [Poster("new")] + rows)
            try grid.render([inserted, second, tail])
            try await waitUntil { leading(view, 0, 8) && leading(view, 1, 4) }
            #expect(view.contentOffset.y == y)
            try grid.render([second, tail])
            try await waitUntil { view.numberOfSections == 2 && leading(view, 0, 4) }
            try grid.render([second, inserted, tail])
            try await waitUntil { leading(view, 0, 4) && leading(view, 1, 8) }
            host.frame.size.width = 530
            host.layoutIfNeeded()
            try await waitUntil { leading(view, 0, 4) && leading(view, 1, 8) }
            let copy = PlateaController()
            copy.restoreRailPositions(grid.railPositions)
            let otherWindow = try await window(for: copy)
            defer { otherWindow.isHidden = true }
            try copy.render([first, second, tail])
            try await waitUntil { leading(copy.collectionView, 0, 7) && leading(copy.collectionView, 1, 4) }
            copy.preservesRailPositions = false
            #expect(copy.railPositions.isEmpty)
        }

        @Test("A partially visible rail returns after a placeholder without moving the page", arguments: [false, true])
        func railAfterPlaceholder(rtl: Bool) async throws {
            let grid = PlateaController()
            grid.preservesRailPositions = true
            let view = grid.collectionView
            view.semanticContentAttribute = rtl ? .forceRightToLeft : .forceLeftToRight
            let host = try await window(for: grid)
            defer { host.isHidden = true }
            let cards = (0..<20).map { Poster(String($0)) }
            let row = GridSection(id: "row", layout: rail, items: cards)
            let tail = GridSection(id: "tail", layout: .fullWidth(height: 76), items: cards)
            try grid.render([row, tail])
            try await waitUntil { grid.visibleCell(in: "row", slotID: "0") != nil }
            view.scrollToItem(at: .init(item: 7, section: 0), at: rtl ? .right : .left, animated: false)
            try await waitUntil { grid.railPositions["row"] == "7" }
            view.contentOffset.y = 90
            view.layoutIfNeeded()
            let placeholder = GridSection(id: "row", layout: .fullWidth(height: 190), items: [Poster("retry")])
            try grid.render([placeholder, tail])
            try await waitUntil { grid.visibleCell(in: "row", slotID: "retry") != nil }
            #expect(grid.railPositions["row"] == "7")
            let before = view.contentOffset
            try grid.render([row, tail])
            try await waitUntil {
                guard let card = grid.visibleCell(in: "row", slotID: "7") else { return false }
                let frame = card.convert(card.bounds, to: view)
                let inset = rtl ? view.bounds.maxX - frame.maxX : frame.minX - view.bounds.minX
                return abs(inset - row.spacing.horizontalInset) < 1
            }
            #expect(view.contentOffset == before)
            #expect(grid.railPositions["row"] == "7")
        }

        @Test("Offscreen restoration waits for display and ignores absent cards")
        func deferredRail() async throws {
            let grid = PlateaController()
            let host = try await window(for: grid)
            defer { host.isHidden = true }
            let rows = (0..<25).map { Poster(String($0)) }
            let view = grid.collectionView
            try grid.render([
                .init(id: "list", layout: .fullWidth(height: 76), items: rows),
                .init(id: "later", layout: rail, items: rows),
            ])
            try await waitUntil { view.cellForItem(at: .init(item: 0, section: 0)) != nil }
            let before = view.contentOffset
            grid.restoreRailPositions(["later": "10"])
            try await Task.sleep(for: .milliseconds(75))
            #expect(view.contentOffset == before)
            #expect(grid.scroll(toSection: "later", animated: false))
            try await waitUntil {
                guard let cell = view.cellForItem(at: .init(item: 10, section: 1)) else { return false }
                return abs(cell.convert(cell.bounds, to: view).minX - 16) < 1
            }
            grid.restoreRailPositions(["later": "missing"])
            try await waitUntil { grid.railPositions["later"] != "missing" }
            view.scrollToItem(at: .init(item: 3, section: 1), at: .left, animated: false)
            try await waitUntil { grid.railPositions["later"] == "3" }
        }
    }
#endif
