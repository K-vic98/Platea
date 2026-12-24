// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

#if canImport(UIKit)
    import Testing
    import UIKit
    @testable import Platea

    @MainActor
    extension PlateaControllerTests {
        @Test("An embedded grid lays out in a partial screen and routes selection without child containment")
        func embeddedGrid() async throws {
            let host = UIViewController()
            let window = try testWindow(height: 700)
            try await window.showForTesting(host)
            defer { window.isHidden = true }

            let grid = PlateaGridView()
            let collection = grid.collectionView
            collection.contentInsetAdjustmentBehavior = .never
            var selected: [String] = []
            try grid.register(Poster.self, cell: UICollectionViewCell.self) { cell, poster in
                cell.accessibilityLabel = poster.title
            } onSelect: {
                selected.append($0.model.title)
            }
            try grid.render([.init(id: "films", layout: .list, items: [Poster("a")])])

            grid.translatesAutoresizingMaskIntoConstraints = false
            host.view.addSubview(grid)
            let width = grid.widthAnchor.constraint(equalToConstant: 280)
            NSLayoutConstraint.activate([
                grid.topAnchor.constraint(equalTo: host.view.topAnchor, constant: 100),
                grid.centerXAnchor.constraint(equalTo: host.view.centerXAnchor),
                grid.heightAnchor.constraint(equalToConstant: 210),
                width,
            ])
            host.view.layoutIfNeeded()
            #expect(host.children.isEmpty)
            #expect(collection.delegate === grid)
            #expect(collection.prefetchDataSource === grid)
            #expect(collection.frame == CGRect(x: 0, y: 0, width: 280, height: 210))
            try await eventually { grid.visibleCell(in: "films", slotID: "a") != nil }

            width.constant = 320
            host.view.layoutIfNeeded()
            #expect(collection.frame == grid.bounds)
            #expect(collection.bounds.width == 320)
            let update = try GridSnapshot([.init(id: "films", layout: .list, items: [Poster("a", 42, "New")])])
            try grid.render(update)
            try await eventually { grid.visibleCell(in: "films", slotID: "a")?.accessibilityLabel == "New" }
            let path = IndexPath(item: 0, section: 0)
            collection.delegate?.collectionView?(collection, performPrimaryActionForItemAt: path)
            #expect(selected == ["New"])
        }

        @Test("Detaching stops sampling and prefetching. Reattaching keeps registrations and impression history")
        func embeddedGridLifetime() async throws {
            let host = UIViewController()
            let window = try testWindow(height: 640)
            try await window.showForTesting(host)
            defer { window.isHidden = true }
            let grid = PlateaGridView(frame: CGRect(x: 0, y: 90, width: 320, height: 220))
            try grid.register(Poster.self, cell: UICollectionViewCell.self) { _, _ in }
            var seen: [String] = []
            grid.onImpression(minimumDuration: .zero) { seen.append($0.slotID) }
            try grid.render([.init(id: "films", layout: .fullWidth(height: 70), items: [Poster("a")])])
            #expect(grid.visibility?.link == nil)
            host.view.addSubview(grid)
            try await eventually { seen == ["a"] }
            var started = false
            var cancelled = false
            grid.prefetch(Poster.self) { _, _ in
                started = true
                do { try await Task.sleep(for: .seconds(30)) } catch { cancelled = Task.isCancelled }
            }
            grid.collectionView.prefetchDataSource?.collectionView(
                grid.collectionView, prefetchItemsAt: [IndexPath(item: 0, section: 0)])
            try await eventually { started }
            grid.removeFromSuperview()
            #expect(grid.visibility?.link == nil)
            try await eventually { cancelled }

            grid.isImpressionTrackingPaused = true
            try grid.render([.init(id: "films", layout: .fullWidth(height: 70), items: [Poster("a"), Poster("b")])])
            host.view.addSubview(grid)
            #expect(grid.visibility?.link == nil)
            grid.isImpressionTrackingPaused = false
            try await eventually { seen == ["a", "b"] }
        }

        @Test("A retained grid keeps handling selection, prefetch and impressions after its controller is released")
        func retainedGrid() async throws {
            let host = UIViewController()
            let window = try testWindow(height: 640)
            try await window.showForTesting(host)
            defer { window.isHidden = true }

            var screen: PlateaController? = PlateaController()
            let released = { [weak screen] in screen == nil }
            var selected: [String] = []
            var seen: [String] = []
            var prefetched: [String] = []
            try screen?.register(Poster.self, cell: UICollectionViewCell.self) { _, _ in
            } onSelect: {
                selected.append($0.model.slotID)
            }
            screen?.prefetch(Poster.self) { _, poster in prefetched.append(poster.slotID) }
            screen?.onImpression(minimumDuration: .zero) { seen.append($0.slotID) }
            try screen?.render([.init(id: "films", layout: .fullWidth(height: 70), items: [Poster("a")])])
            let grid = try #require(screen?.view as? PlateaGridView)
            screen = nil
            try await eventually { released() }

            grid.frame = CGRect(x: 0, y: 100, width: 300, height: 190)
            host.view.addSubview(grid)
            try await eventually { grid.visibleCell(in: "films", slotID: "a") != nil }
            let collection = grid.collectionView
            #expect(collection.delegate === grid)
            #expect(collection.prefetchDataSource === grid)
            let path = IndexPath(item: 0, section: 0)
            collection.prefetchDataSource?.collectionView(collection, prefetchItemsAt: [path])
            collection.delegate?.collectionView?(collection, performPrimaryActionForItemAt: path)
            #expect(selected == ["a"])
            try await eventually { seen == ["a"] && prefetched == ["a"] }
        }

        @Test("Creating a controller alone does not allocate a grid")
        func lazyGrid() {
            let screen = PlateaController()
            #expect(screen.hostedGrid == nil)
            #expect(!screen.isViewLoaded)
        }

        @Test("The controller and its root grid share one registration, snapshot and visibility session")
        func controllerHostsGrid() async throws {
            let screen = PlateaController()
            let grid = screen.gridView
            #expect(!screen.isViewLoaded)
            #expect(screen.collectionView === grid.collectionView)
            try grid.register(Poster.self, cell: UICollectionViewCell.self) { _, _ in }
            try screen.render([.init(id: "shelf", layout: .list, items: [Poster("a")])])
            #expect(screen.view === grid)
            #expect(screen.collectionView.numberOfItems(inSection: 0) == 1)
            screen.preservesReadingPosition = true
            grid.preservesRailPositions = true
            #expect(grid.preservesReadingPosition && screen.preservesRailPositions)
            grid.preservesReadingPosition = false
            #expect(!screen.preservesReadingPosition)
            #expect(screen.collectionView.delegate === grid)
            #expect(screen.collectionView.prefetchDataSource === grid)
            screen.collectionView.delegate?.collectionView?(
                screen.collectionView, performPrimaryActionForItemAt: IndexPath(item: 0, section: 0))
            #expect(grid.activatedID?.slot == "a")
            #expect(screen.canFocusItem == nil && screen.willDisplayItem == nil)
            let window = try testWindow(height: 600)
            try await window.showForTesting(screen)
            defer { window.isHidden = true }
            screen.onImpression(minimumDuration: .zero) { _ in }
            try await eventually { grid.visibility?.link != nil }
            screen.beginAppearanceTransition(false, animated: false)
            #expect(grid.window === window)
            #expect(grid.visibility?.link == nil)
            screen.endAppearanceTransition()
            screen.beginAppearanceTransition(true, animated: false)
            #expect(grid.visibility?.link == nil)
            screen.endAppearanceTransition()
            #expect(grid.visibility?.link != nil)
        }
    }
#endif
