// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

#if canImport(UIKit)
    import Testing
    import UIKit
    @testable import Platea

    @MainActor
    extension PlateaControllerTests {
        @Test("Coalesce prefetch hints and cancel work on reversal or model replacement")
        func prefetchCancellation() async throws {
            let grid = PlateaController()
            try grid.register(Poster.self, cell: UICollectionViewCell.self) { _, _ in }
            var started = [String]()
            var stopped = [String]()
            grid.prefetch(Poster.self) { context, item in
                #expect(context.slotID == "a")
                started.append("\(context.sectionID)-\(item.title)-\(context.remaining)")
                do { try await Task.sleep(for: .seconds(30)) } catch { stopped.append(item.title) }
            }
            let view = grid.collectionView
            let path = IndexPath(item: 0, section: 0)
            let first = GridSection(id: "film", layout: catalog, items: [Poster("a"), Poster("b")])
            try grid.render([first])
            #expect(view.prefetchDataSource === grid.gridView)
            view.prefetchDataSource?.collectionView(view, prefetchItemsAt: [path, path])
            for _ in 0..<40 where started.isEmpty { try await Task.sleep(for: .milliseconds(5)) }
            #expect(started == ["film-First-1"])
            grid.gridView.collectionView(view, cancelPrefetchingForItemsAt: [path])
            grid.gridView.collectionView(view, prefetchItemsAt: [path])
            for _ in 0..<40 where started.count < 2 || stopped.isEmpty { try await Task.sleep(for: .milliseconds(5)) }
            #expect(stopped.count == 1)
            try grid.render([first])
            await Task.yield()
            #expect(stopped.count == 1)
            try grid.render([.init(id: "film", layout: catalog, items: [Poster("a", 42, "Other")])])
            for _ in 0..<40 where stopped.count < 2 { try await Task.sleep(for: .milliseconds(5)) }
            #expect(stopped == ["First", "First"])
            grid.gridView.collectionView(view, prefetchItemsAt: [path])
            for _ in 0..<40 where started.count < 3 { try await Task.sleep(for: .milliseconds(5)) }
            #expect(started.last == "film-Other-0")
            grid.viewDidDisappear(false)
            for _ in 0..<40 where stopped.count < 3 { try await Task.sleep(for: .milliseconds(5)) }
            #expect(stopped.last == "Other")
        }

        @Test("A snapshot and a loader change cancel only the affected prefetch jobs")
        func prefetchBatchCancellation() async throws {
            let grid = PlateaController()
            try grid.register(Poster.self, cell: UICollectionViewCell.self) { _, _ in }
            try grid.register(Banner.self, cell: UICollectionViewCell.self) { _, _ in }
            var started = Set<String>()
            var cancelled = Set<String>()
            func load(_ slot: String) async {
                started.insert(slot)
                do { try await Task.sleep(for: .seconds(30)) } catch { cancelled.insert(slot) }
            }
            grid.prefetch(Poster.self) { hint, _ in await load(hint.slotID) }
            grid.prefetch(Banner.self) { hint, _ in await load(hint.slotID) }
            let banner = Banner(slotID: "hero")
            let items: [any GridItemModel] = [Poster("a"), Poster("b"), banner, Poster("c"), Poster("d")]
            try grid.render([.init(id: "list", layout: .list, items: items)])
            let paths = items.indices.map { IndexPath(item: $0, section: 0) }
            grid.gridView.collectionView(grid.collectionView, prefetchItemsAt: paths)
            try await eventually { started.count == items.count }
            try grid.render([
                .init(id: "list", layout: .list, items: [Poster("a"), Poster("b", 42, "Updated"), banner, Poster("c")])
            ])
            try await eventually { cancelled == ["b", "d"] }
            grid.prefetch(Poster.self, perform: nil)
            try await eventually { cancelled == ["a", "b", "c", "d"] }
            grid.cancelPrefetching()
            try await eventually { cancelled == started }
        }

        @Test("A running prefetch releases its owner and receives cancellation on teardown")
        func prefetchLifetime() async throws {
            var prefetcher: GridPrefetcher? = GridPrefetcher()
            let released = { [weak prefetcher] in prefetcher == nil }
            let id = CellID(section: "list", slot: "a", renderer: ObjectIdentifier(Poster.self))
            let context = GridPrefetchContext(sectionID: id.section, slotID: id.slot, remaining: 0, size: .zero)
            var started = false
            var cancelled = false
            prefetcher?.register(id.renderer) { _, _ in
                started = true
                do { try await Task.sleep(for: .seconds(30)) } catch { cancelled = Task.isCancelled }
            }
            prefetcher?.prefetch(context, id: id, model: Poster(id.slot), path: IndexPath(item: 0, section: 0))
            try await eventually { started }
            prefetcher = nil
            #expect(released())
            try await eventually { cancelled }
        }

        @Test("Removing a prefetch handler cancels work for its type and keeps continuation active")
        func removePrefetch() async throws {
            let grid = PlateaController()
            try grid.register(Poster.self, cell: UICollectionViewCell.self) { _, _ in }
            try grid.render([.init(id: "cards", layout: .list, items: [Poster("one")])])
            let view = grid.collectionView
            let path = IndexPath(item: 0, section: 0)
            var started = 0
            var cancelled = false
            var hits = 0
            grid.prefetch(Poster.self) { _, _ in
                started += 1
                do { try await Task.sleep(for: .seconds(20)) } catch { cancelled = Task.isCancelled }
            }
            grid.gridView.collectionView(view, prefetchItemsAt: [path])
            try await settle { started == 1 }
            grid.prefetch(Poster.self, perform: nil)
            try await settle { cancelled }
            grid.onNearEnd(of: "cards") { _ in hits += 1 }
            grid.gridView.collectionView(view, prefetchItemsAt: [path])
            try await settle { hits == 1 }
            #expect(started == 1)
        }
    }
#endif
