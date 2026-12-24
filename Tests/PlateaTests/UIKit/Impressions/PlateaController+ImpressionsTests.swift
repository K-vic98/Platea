// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

#if canImport(UIKit)
    import Platea
    import Testing
    import UIKit

    @MainActor
    extension PlateaControllerTests {
        @Test("Pausing in the first impression callback keeps the other placements eligible")
        func pauseDuringDelivery() async throws {
            let grid = PlateaController()
            let host = try await window(for: grid)
            defer { host.isHidden = true }
            let rows = ["a", "b", "c"].map { Poster($0) }
            try grid.render([.init(id: "list", layout: .fullWidth(height: 80), items: rows)])
            grid.collectionView.layoutIfNeeded()
            try #require(grid.collectionView.visibleCells.count == rows.count)
            var seen: [String] = []
            grid.onImpression(minimumDuration: .zero) { [weak grid] event in
                seen.append(event.slotID)
                if seen.count == 1 { grid?.isImpressionTrackingPaused = true }
            }
            try await waitUntil { grid.isImpressionTrackingPaused }
            #expect(seen.count == 1)
            grid.isImpressionTrackingPaused = false
            try await waitUntil { seen.count >= rows.count }
            #expect(seen.sorted() == ["a", "b", "c"])
        }

        @Test("Resetting in the first callback discards the remaining impressions from the old session")
        func resetDuringDelivery() async throws {
            let grid = PlateaController()
            let host = try await window(for: grid)
            defer { host.isHidden = true }
            let rows = ["a", "b", "c"].map { Poster($0) }
            try grid.render([.init(id: "list", layout: .fullWidth(height: 80), items: rows)])
            grid.collectionView.layoutIfNeeded()
            try #require(grid.collectionView.visibleCells.count == rows.count)
            var didReset = false
            var seen: [String] = []
            grid.onImpression(minimumDuration: .zero) { [weak grid] event in
                if didReset {
                    seen.append(event.slotID)
                } else {
                    didReset = true
                    grid?.resetImpressions()
                }
            }
            try await waitUntil { seen.count >= rows.count }
            #expect(seen.sorted() == ["a", "b", "c"])
        }

        @Test("Exclude prefetched and clipped cards, suppress repeats and suspend measurements")
        func qualifiedImpressions() async throws {
            let grid = PlateaController()
            var hits: [GridImpression] = []
            grid.onImpression(minimumVisibleFraction: 0.9, minimumDuration: .milliseconds(120)) { hits.append($0) }
            let host = try await window(for: grid)
            defer { host.isHidden = true }
            let rows = (0..<20).map { Poster(String($0)) }
            try grid.render([.init(id: "a", layout: rail, items: rows)])
            let view = grid.collectionView
            view.layoutIfNeeded()
            grid.gridView.collectionView(view, prefetchItemsAt: [.init(item: 8, section: 0)])
            try await waitUntil { hits.count >= 2 }
            #expect(Set(hits.map(\.slotID)) == ["0", "1"])
            #expect(hits.allSatisfy { $0.visibleFraction >= 0.9 && $0.duration >= .milliseconds(120) })
            grid.isImpressionTrackingPaused = true
            view.scrollToItem(at: .init(item: 8, section: 0), at: .left, animated: false)
            try await Task.sleep(for: .milliseconds(350))
            #expect(hits.count == 2)
            grid.isImpressionTrackingPaused = false
            try await waitUntil { hits.contains { $0.slotID == "8" } }
            view.scrollToItem(at: .init(item: 0, section: 0), at: .left, animated: false)
            try await Task.sleep(for: .milliseconds(350))
            #expect(hits.filter { $0.slotID == "0" }.count == 1)
            grid.resetImpressions()
            try await waitUntil { hits.filter { $0.slotID == "0" }.count == 2 }
            grid.onImpression(perform: nil)
            let previous = hits.count
            view.scrollToItem(at: .init(item: 12, section: 0), at: .left, animated: false)
            try await Task.sleep(for: .milliseconds(350))
            #expect(hits.count == previous)
        }

        @Test("An eligible copy is enough to count a logical placement")
        func repeatedImpressions() async throws {
            let grid = PlateaController()
            try grid.register(Poster.self, cell: UICollectionViewCell.self) { cell, model in
                cell.accessibilityLabel = model.slotID
            }
            let window = try testWindow(height: 630)
            try await window.showForTesting(grid)
            defer { window.isHidden = true }
            let view = grid.collectionView
            view.contentInsetAdjustmentBehavior = .never
            try grid.render([
                GridSection(
                    id: "loop", layout: .loopingGrid(columns: 1, height: 100),
                    items: [Poster("a"), Poster("b")], spacing: .zero)
            ])
            for _ in 0..<90 where view.numberOfItems(inSection: 0) <= 2 {
                try await Task.sleep(for: .milliseconds(20))
            }
            try #require(view.numberOfItems(inSection: 0) > 2)
            view.contentOffset.y = 55
            view.layoutIfNeeded()
            try await Task.sleep(for: .milliseconds(100))
            let visible = view.visibleCells
            let fullyVisible = Set(
                visible.compactMap { cell in
                    view.bounds.contains(cell.frame) ? cell.accessibilityLabel : nil
                })
            try #require(fullyVisible == Set(["a", "b"]))
            var hits: [GridImpression] = []
            grid.onImpression(minimumVisibleFraction: 0.95, minimumDuration: .zero) { hits.append($0) }
            for _ in 0..<90 where hits.count < fullyVisible.count {
                try await Task.sleep(for: .milliseconds(20))
            }
            grid.onImpression(perform: nil)
            #expect(Set(hits.map(\.slotID)) == fullyVisible)
            #expect(hits.count == fullyVisible.count)
            #expect(hits.allSatisfy { $0.visibleFraction == 1 })
        }
    }
#endif
