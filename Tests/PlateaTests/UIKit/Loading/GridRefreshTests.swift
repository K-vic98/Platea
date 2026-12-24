// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

#if canImport(UIKit)
    import Platea
    import Testing
    import UIKit

    @MainActor
    extension PlateaControllerTests {
        @Test("Pulling a short list awaits one action, preserving the snapshot and restoring bounce on removal")
        func pullRefresh() async throws {
            let grid = PlateaController()
            try grid.register(Poster.self, cell: UICollectionViewCell.self) { _, _ in }
            try grid.render([.init(id: "shop", layout: .list, items: [Poster("one")])])
            let view = grid.collectionView
            view.alwaysBounceVertical = false
            var count = 0
            let (events, finish) = AsyncStream<Void>.makeStream()
            grid.onRefresh {
                count += 1
                if count == 1 { for await _ in events { break } }
            }
            let window = try testWindow(height: 620)
            try await window.showForTesting(grid)
            defer { window.isHidden = true }
            let control = try #require(view.refreshControl)
            #expect(view.alwaysBounceVertical)
            control.beginRefreshing()
            control.sendActions(for: .valueChanged)
            control.sendActions(for: .valueChanged)
            try await eventually { count == 1 }
            #expect(control.isRefreshing)
            #expect(view.numberOfItems(inSection: 0) == 1)
            finish.finish()
            try await eventually { !control.isRefreshing }
            control.sendActions(for: .valueChanged)
            try await eventually { count == 2 }
            grid.onRefresh(perform: nil)
            #expect(!view.alwaysBounceVertical && view.refreshControl == nil)
        }

        @Test("Changing controls cancels pending and running handlers without taking ownership of client controls")
        func replaceRefresh() async throws {
            let grid = PlateaController()
            let view = grid.collectionView
            let owned = UIRefreshControl()
            let custom = UIRefreshControl()
            view.refreshControl = owned
            grid.onRefresh { Issue.record("A client control is already installed") }
            #expect(view.refreshControl === owned)
            view.refreshControl = nil
            grid.onRefresh { Issue.record("A cancelled task must not start") }
            let first = try #require(view.refreshControl)
            first.sendActions(for: .valueChanged)
            grid.onRefresh(perform: nil)
            var started = false
            var cancelled = false
            grid.onRefresh(using: custom) {
                started = true
                do { try await Task.sleep(for: .seconds(20)) } catch { cancelled = Task.isCancelled }
            }
            let window = try testWindow(height: 620)
            try await window.showForTesting(grid)
            defer { window.isHidden = true }
            #expect(view.refreshControl === custom)
            custom.beginRefreshing()
            #expect(custom.isRefreshing)
            custom.sendActions(for: .valueChanged)
            try await eventually { started }
            let next = UIRefreshControl()
            var calls = 0
            grid.onRefresh(using: next) { calls += 1 }
            try await eventually { cancelled }
            #expect(!custom.isRefreshing && view.refreshControl === next)
            custom.sendActions(for: .valueChanged)
            next.sendActions(for: .valueChanged)
            try await eventually { calls == 1 }
            view.refreshControl = owned
            grid.onRefresh(perform: nil)
            #expect(view.refreshControl === owned)
        }

        @Test("An old owner cannot end refresh after a control moves to another screen")
        func transferredRefresh() async throws {
            let first = PlateaController()
            let next = PlateaController()
            let window = try testWindow(height: 620)
            try await window.showForTesting(next)
            defer { window.isHidden = true }
            let control = UIRefreshControl()
            let (events, finish) = AsyncStream<Void>.makeStream()
            defer { finish.finish() }
            var started = false
            var completed = false
            first.onRefresh(using: control) {
                started = true
                for await _ in events { break }
                completed = true
            }
            control.sendActions(for: .valueChanged)
            try await eventually { started }
            first.collectionView.refreshControl = nil
            try #require(control.superview == nil)
            let (pending, end) = AsyncStream<Void>.makeStream()
            defer { end.finish() }
            var secondStarted = false
            next.onRefresh(using: control) {
                secondStarted = true
                for await _ in pending { break }
            }
            control.beginRefreshing()
            control.sendActions(for: .valueChanged)
            try await eventually { secondStarted && control.isRefreshing }
            finish.finish()
            try await eventually { completed }
            #expect(control.isRefreshing)
            first.onRefresh(perform: nil)
            #expect(next.collectionView.refreshControl === control)
            #expect(control.isRefreshing)
            end.finish()
            try await eventually { !control.isRefreshing }
        }

        @Test("An invalid replacement leaves the current refresh action installed")
        func rejectUnavailableControl() async throws {
            let grid = PlateaController()
            var hits = 0
            grid.onRefresh { hits += 1 }
            let first = try #require(grid.collectionView.refreshControl)
            let other = UIScrollView()
            let taken = UIRefreshControl()
            other.refreshControl = taken
            let host = try testWindow(height: 640)
            try await host.showForTesting(grid)
            defer { host.isHidden = true }
            try #require(taken.superview != nil)
            grid.onRefresh(using: taken) { hits += 100 }
            #expect(other.refreshControl === taken)
            #expect(grid.collectionView.refreshControl === first)
            first.sendActions(for: .valueChanged)
            try await eventually { hits == 1 }
            grid.onRefresh(using: first) { hits += 1 }
            #expect(grid.collectionView.refreshControl === first)
            first.sendActions(for: .valueChanged)
            try await eventually { hits == 2 }
        }

        @Test("An action cancelling its own task allows a second pull")
        func handlerCancelsItself() async throws {
            let grid = PlateaController()
            var hits = 0
            grid.onRefresh {
                hits += 1
                if hits == 1 { withUnsafeCurrentTask { $0?.cancel() } }
            }
            let host = try testWindow(height: 640)
            try await host.showForTesting(grid)
            defer { host.isHidden = true }
            let control = try #require(grid.collectionView.refreshControl)
            control.beginRefreshing()
            control.sendActions(for: .valueChanged)
            try await eventually { hits == 1 && !control.isRefreshing }
            control.sendActions(for: .valueChanged)
            try await eventually { hits == 2 }
        }

        @Test("Releasing a controller cancels its refresh even when the grid stays alive")
        func cancelHostedRefresh() async throws {
            var screen: PlateaController? = PlateaController()
            let grid = try #require(screen?.gridView)
            var started = false
            var cancelled = false
            screen?.onRefresh {
                started = true
                do { try await Task.sleep(for: .seconds(20)) } catch { cancelled = Task.isCancelled }
            }
            let control = try #require(grid.collectionView.refreshControl)
            control.sendActions(for: .valueChanged)
            try await eventually { started }
            screen = nil
            try await eventually { cancelled && grid.collectionView.refreshControl == nil }
        }

        @Test("Controller cleanup leaves a new standalone refresh on the same control intact")
        func replaceHostedRefresh() async throws {
            var screen: PlateaController? = PlateaController()
            let grid = try #require(screen?.gridView)
            var hits = 0
            screen?.onRefresh { hits += 100 }
            let control = try #require(grid.collectionView.refreshControl)
            screen = nil
            grid.onRefresh(using: control) { hits += 1 }
            control.sendActions(for: .valueChanged)
            try await eventually { hits == 1 }
            #expect(grid.collectionView.refreshControl === control)
        }

        @Test("A pending UIKit refresh does not retain the grid and is cancelled on release")
        func cancelOnRelease() async throws {
            var grid: PlateaController? = PlateaController()
            let released = { [weak grid] in grid == nil }
            var started = false
            var cancelled = false
            grid?.onRefresh {
                started = true
                do { try await Task.sleep(for: .seconds(20)) } catch { cancelled = Task.isCancelled }
            }
            let view = try #require(grid?.collectionView)
            let control = try #require(view.refreshControl)
            control.sendActions(for: .valueChanged)
            try await eventually { started }
            grid = nil
            try await eventually { released() && cancelled && view.refreshControl == nil }
        }
    }
#endif
