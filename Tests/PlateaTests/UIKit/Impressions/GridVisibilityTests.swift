// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

#if canImport(UIKit)
    import Testing
    import UIKit
    @testable import Platea

    @MainActor
    extension PlateaControllerTests {
        @Test("Impressions stop synchronously, skip hidden ancestors and release their display link")
        func sceneImpressions() async throws {
            let probe = GridSettingsProbe()
            let grid = PlateaController()
            let window = try testWindow(height: 620)
            let scene = try #require(window.windowScene)
            try await window.showForTesting(grid)
            defer { window.isHidden = true }
            try grid.register(Poster.self, cell: UICollectionViewCell.self) { _, _ in }
            try grid.render([.init(id: "list", layout: .fullWidth(height: 100), items: [Poster("a")])])
            let view = grid.collectionView
            view.layoutIfNeeded()
            try #require(view.visibleCells.count == 1)
            var seen: [String] = []
            let id = CellID(section: "list", slot: "a", renderer: ObjectIdentifier(Poster.self))
            var tracker: GridVisibility? = GridVisibility(
                view: view, environment: probe.environment, fraction: 0.5, duration: .zero,
                identifier: { _ in id }, perform: { seen.append($0.slotID) })
            tracker?.setVisible(true)
            #expect(tracker?.link != nil)
            view.alpha = 0
            tracker?.sample()
            #expect(seen.isEmpty)
            view.alpha = 1
            let offset = view.contentOffset
            view.contentInset = .init(top: 200, left: 0, bottom: view.bounds.height, right: 0)
            view.contentOffset = .zero
            view.layoutIfNeeded()
            try #require(view.visibleCells.count == 1)
            tracker?.sample()
            #expect(seen.isEmpty)
            view.contentInset = .zero
            view.contentOffset = offset
            view.layoutIfNeeded()
            tracker?.sample()
            #expect(seen == ["a"])
            probe.center.post(name: UIScene.willDeactivateNotification, object: scene)
            #expect(tracker?.link == nil)
            tracker?.paused = true
            tracker?.paused = false
            #expect(tracker?.link == nil)
            tracker?.reset()
            tracker?.sample()
            #expect(seen == ["a"])
            probe.center.post(name: UIScene.didActivateNotification, object: scene)
            let released = { [weak clock = tracker?.link] in clock == nil }
            #expect(!released())
            tracker?.sample()
            #expect(seen == ["a", "a"])
            let ownerReleased = { [weak tracker] in tracker == nil }
            tracker = nil
            #expect(ownerReleased())
            try await eventually { released() }
        }

        @Test("Impressions account for clipping and combined opacity above and below the collection")
        func impressionAncestors() async throws {
            let window = try testWindow(height: 620)
            let host = UIViewController()
            try await window.showForTesting(host)
            defer { window.isHidden = true }
            let container = UIView(frame: CGRect(x: 20, y: 100, width: 150, height: 200))
            container.clipsToBounds = true
            host.view.addSubview(container)
            let grid = PlateaController()
            host.addChild(grid)
            grid.view.frame = CGRect(x: 0, y: 0, width: 300, height: 200)
            container.addSubview(grid.view)
            grid.didMove(toParent: host)
            let view = grid.collectionView
            view.contentInsetAdjustmentBehavior = .never
            try grid.register(Poster.self, cell: UICollectionViewCell.self) { _, _ in }
            try grid.render([.init(id: "list", layout: .fullWidth(height: 100), items: [Poster("a")], spacing: .zero)])
            view.layoutIfNeeded()
            let cell = try #require(view.visibleCells.first)
            try #require(cell.bounds.width == 300)
            let id = CellID(section: "list", slot: "a", renderer: ObjectIdentifier(Poster.self))
            var fractions: [Double] = []
            let tracker = GridVisibility(
                view: view, environment: GridEnvironment(), fraction: 0, duration: .zero,
                identifier: { _ in id }, perform: { fractions.append($0.visibleFraction) })
            tracker.setVisible(true)
            defer { tracker.setVisible(false) }
            container.isHidden = true
            tracker.sample()
            #expect(fractions.isEmpty)
            container.isHidden = false
            container.alpha = 0.125
            cell.alpha = 0.0625
            tracker.sample()
            #expect(fractions.isEmpty)
            cell.alpha = 0.125
            tracker.sample()
            #expect(fractions == [0.5])
            tracker.reset()
            container.clipsToBounds = false
            tracker.sample()
            #expect(fractions == [0.5, 1])
        }

        @Test("A detached collection can miss scene activation and resume on its next appearance")
        func detachedDuringActivation() async throws {
            let probe = GridSettingsProbe()
            let window = try testWindow(height: 620)
            let scene = try #require(window.windowScene)
            let host = UIViewController()
            try await window.showForTesting(host)
            defer { window.isHidden = true }
            let view = UICollectionView(frame: host.view.bounds, collectionViewLayout: UICollectionViewFlowLayout())
            host.view.addSubview(view)
            let tracker = GridVisibility(
                view: view, environment: probe.environment, fraction: 0.5, duration: .zero,
                identifier: { _ in nil }, perform: { _ in Issue.record("Unexpected impression") })
            tracker.setVisible(true)
            #expect(tracker.link != nil)
            probe.center.post(name: UIScene.willDeactivateNotification, object: scene)
            #expect(tracker.link == nil)
            tracker.setVisible(false)
            view.removeFromSuperview()
            probe.center.post(name: UIScene.didActivateNotification, object: scene)
            #expect(tracker.link == nil)
            host.view.addSubview(view)
            tracker.setVisible(true)
            #expect(tracker.link != nil)
            tracker.setVisible(false)
        }
    }
#endif
