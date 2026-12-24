// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

#if canImport(UIKit)
    import Testing
    import UIKit
    @testable import Platea

    @MainActor
    extension PlateaControllerTests {
        @Test("A stale prefetch candidate cannot hide a valid later slot in the same batch during an insert")
        func pendingPrefetchBatch() async throws {
            let grid = PlateaController()
            grid.gridView.environment.accessibility = { GridAccessibility() }
            try grid.register(Poster.self, cell: UICollectionViewCell.self) { _, _ in }
            let window = try testWindow(height: 640)
            try await window.showForTesting(grid)
            defer { window.isHidden = true }
            let view = grid.collectionView
            view.isPrefetchingEnabled = false
            let head = GridSection(id: "header", layout: .fullWidth(height: 80), items: [Poster("title")])
            var cards = (0..<40).map { Poster(String($0)) }
            let films = GridSection(id: "films", layout: .fullWidth(height: 80), items: cards)
            try grid.render([films])
            try await eventually { view.cellForItem(at: .init(item: 0, section: 0)) != nil }
            try grid.render([head, films], animated: true)
            cards[38].title = "New"
            try grid.render([.init(id: "films", layout: films.layout, items: cards)])
            try #require(view.numberOfSections == 2)

            var received: [String] = []
            grid.onNearEnd(of: "films", within: 1) { received.append($0.slotID) }
            let changed = IndexPath(item: 38, section: 1)
            let last = IndexPath(item: 39, section: 1)
            grid.gridView.collectionView(view, willDisplay: UICollectionViewCell(), forItemAt: changed)
            grid.gridView.collectionView(view, prefetchItemsAt: [changed, last])
            try await eventually { grid.gridView.displayedSection("header") == nil }
            #expect(received == ["39"])
        }

        @Test("A pending hint with an invalid remaining count cannot displace another section's request")
        func reconcileHintBounds() async throws {
            let hints = GridPaginationHints()
            let snapshot = try GridSnapshot(
                ["negative", "pastEnd", "valid"].map { GridSection(id: $0, layout: .list, items: [Poster("one")]) })
            var received: [String] = []
            for (section, remaining) in [("negative", Int.min), ("pastEnd", 1), ("valid", 0)] {
                hints.observe(section, within: 1, trigger: .prefetchAndDisplay) { received.append($0.sectionID) }
                let context = GridPrefetchContext(sectionID: section, slotID: "one", remaining: remaining, size: .zero)
                hints.offer(context, from: snapshot, pending: nil)
                hints.offer(context, from: snapshot, pending: nil)
            }
            hints.reconcile(snapshot, from: snapshot)
            #expect(received.isEmpty)
            try await eventually { !received.isEmpty }
            #expect(received == ["valid"])
        }

        @Test("Coalesce display and prefetch hints without an image loader and invalidate obsolete work")
        func nearEnd() async throws {
            let grid = PlateaController()
            try grid.register(Poster.self, cell: UICollectionViewCell.self) { _, _ in }
            let rows = (0..<40).map { Poster(String($0)) }
            try grid.render([.init(id: "all", layout: .list, items: rows)])
            let view = grid.collectionView
            var hits: [String] = []
            grid.onNearEnd(of: "all", within: 1) { hits.append($0.slotID) }
            let far = IndexPath(item: 37, section: 0)
            let close = IndexPath(item: 38, section: 0)
            let last = IndexPath(item: 39, section: 0)
            grid.gridView.collectionView(view, prefetchItemsAt: [far, close, last])
            grid.gridView.collectionView(view, willDisplay: UICollectionViewCell(), forItemAt: last)
            #expect(hits.isEmpty)
            try await settle { !hits.isEmpty }
            #expect(hits == ["38"])
            grid.gridView.collectionView(view, willDisplay: UICollectionViewCell(), forItemAt: last)
            try await settle { hits.count == 2 }
            grid.gridView.collectionView(view, prefetchItemsAt: [last])
            grid.cancelPrefetching()
            grid.gridView.collectionView(view, prefetchItemsAt: [last])
            grid.onNearEnd(of: "all", perform: nil)
            grid.gridView.collectionView(view, prefetchItemsAt: [last])
            grid.onNearEnd(of: "all", within: 0) { hits.append($0.slotID) }
            grid.gridView.collectionView(view, prefetchItemsAt: [last])
            var changed = rows
            changed[39].title = "Changed under the same ID"
            try grid.render([.init(id: "all", layout: .list, items: changed)])
            try await Task.sleep(for: .milliseconds(50))
            #expect(hits == ["38", "39"])
            grid.gridView.collectionView(view, prefetchItemsAt: [last])
            try grid.render([.init(id: "all", layout: .list, items: [Poster("other")])])
            try await Task.sleep(for: .milliseconds(50))
            #expect(hits == ["38", "39"])
        }

        @Test("Display-only continuation leaves image prefetch active and waits for UIKit to finish")
        func displayBoundary() async throws {
            let grid = PlateaController()
            try grid.register(Poster.self, cell: UICollectionViewCell.self) { _, _ in }
            let rows = [Poster("one"), Poster("two")]
            try grid.render([.init(id: "cards", layout: .list, items: rows)])
            let view = grid.collectionView
            let last = IndexPath(item: 1, section: 0)
            var loads = 0
            var events: [String] = []
            grid.prefetch(Poster.self) { _, _ in loads += 1 }
            grid.onNearEnd(of: "cards", trigger: .display) { events.append($0.slotID) }
            grid.gridView.collectionView(view, prefetchItemsAt: [last])
            try await settle { loads == 1 }
            #expect(events.isEmpty)
            grid.gridView.collectionView(
                view, willDisplay: UICollectionViewCell(), forItemAt: .init(item: 0, section: 0))
            grid.gridView.collectionView(view, willDisplay: UICollectionViewCell(), forItemAt: last)
            grid.gridView.collectionView(view, willDisplay: UICollectionViewCell(), forItemAt: last)
            #expect(events.isEmpty)
            try await settle { events == ["two"] }
            grid.gridView.collectionView(view, willDisplay: UICollectionViewCell(), forItemAt: last)
            grid.onNearEnd(of: "cards", perform: nil)
            grid.gridView.collectionView(view, willDisplay: UICollectionViewCell(), forItemAt: last)
            grid.gridView.collectionView(view, prefetchItemsAt: [last])
            try await settle { loads == 2 }
            #expect(events == ["two"])
        }

        @Test("A zero threshold can prefetch before display and repeat when the last item appears")
        func lastItemTiming() async throws {
            let grid = PlateaController()
            try grid.register(Poster.self, cell: UICollectionViewCell.self) { _, _ in }
            try grid.render([.init(id: "all", layout: .list, items: [Poster("first"), Poster("last")])])
            let view = grid.collectionView
            let last = IndexPath(item: 1, section: 0)
            var signals: [String] = []
            grid.onNearEnd(of: "all", within: 0) { signals.append("hint " + $0.slotID) }
            grid.willDisplayItem = { section, slot, remaining in
                if section == "all", remaining == 0 { signals.append("display " + slot) }
            }
            grid.gridView.collectionView(view, prefetchItemsAt: [.init(item: 0, section: 0), last])
            try await settle { !signals.isEmpty }
            #expect(signals == ["hint last"])
            grid.gridView.collectionView(view, willDisplay: UICollectionViewCell(), forItemAt: last)
            #expect(signals == ["hint last", "display last"])
            try await settle { signals.count == 3 }
            #expect(signals == ["hint last", "display last", "hint last"])
        }

        @Test("Finishing a list invalidates queued requests before the collection has a window")
        func noPagingAfterCompletion() async throws {
            let grid = PlateaController()
            try grid.register(Poster.self, cell: UICollectionViewCell.self) { _, _ in }
            var requests = 0
            grid.onNearEnd(of: "catalog", within: 8) { _ in requests += 1 }
            let items = [Poster("one"), Poster("two")]
            let view = grid.collectionView
            let last = IndexPath(item: 1, section: 0)
            try grid.render([.init(id: "catalog", layout: .list, items: items)])
            grid.gridView.collectionView(view, prefetchItemsAt: [last])
            try grid.render([.init(id: "catalog", layout: .loopingGrid(columns: 2, height: 100), items: items)])
            grid.gridView.collectionView(view, prefetchItemsAt: [last])
            grid.gridView.collectionView(view, willDisplay: UICollectionViewCell(), forItemAt: last)
            await Task.yield()
            #expect(requests == 0)
        }
    }
#endif
