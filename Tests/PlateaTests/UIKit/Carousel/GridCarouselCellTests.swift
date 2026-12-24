// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

#if canImport(UIKit)
    import Testing
    import UIKit
    @testable import Platea

    @MainActor
    extension PlateaControllerTests {
        @Test("Invalid page dimensions and overflowing insets leave the active carousel intact")
        func invalidPageSize() async throws {
            let (window, cell, pages) = try await carousel(GridSettingsProbe().environment)
            defer { window.isHidden = true }
            let current = try #require(focused(pages))
            let total = pages.numberOfItems(inSection: 0)
            for (width, height, top) in [(CGFloat.greatestFiniteMagnitude, 100, 0), (200, 0, 0), (200, 240, 1_000_000)]
            {
                cell.configure(
                    page: FocusPage.self, count: 1, pageSize: CGSize(width: width, height: CGFloat(height)),
                    top: CGFloat(top)
                ) { _, _ in
                } onSelect: { _ in
                }
                #expect(focused(pages) === current)
                #expect(pages.numberOfItems(inSection: 0) == total)
            }
        }

        @Test("A drag snaps one page, interpolates opacity and restores only the centered page")
        func dragAndSettle() async throws {
            let (window, cell, pages) = try await carousel(GridSettingsProbe().environment)
            defer { window.isHidden = true }
            let start = pages.contentOffset
            let step: CGFloat = 208
            let first = try #require(focused(pages))
            #expect(cell.transitionSource(at: 0) === first)
            #expect(cell.transitionSource(at: 3) == nil)
            let path = try #require(pages.indexPath(for: first))
            cell.collectionView(pages, performPrimaryActionForItemAt: path)
            #expect(cell.transitionSource(at: 0) === first)
            cell.scrollViewWillBeginDragging(pages)
            #expect(!first.ownsFocus)
            pages.contentOffset.x += step / 2
            cell.scrollViewDidScroll(pages)
            #expect(abs(first.alpha - 0.7) < 0.01)
            for (speed, expected) in [(0.25, 2), (0.26, 1), (-0.26, -1)] {
                var target = CGPoint(x: start.x + 1.8 * step, y: 0)
                cell.scrollViewWillEndDragging(
                    pages, withVelocity: CGPoint(x: speed, y: 0), targetContentOffset: &target)
                #expect(abs(target.x - (start.x + CGFloat(expected) * step)) < 0.01)
            }
            pages.contentOffset.x = start.x + step
            cell.scrollViewDidEndDragging(pages, willDecelerate: true)
            #expect(focused(pages) == nil)
            cell.scrollViewDidEndDecelerating(pages)
            #expect(focused(pages)?.accessibilityLabel == "1")
            cell.scrollViewWillBeginDragging(pages)
            pages.contentOffset = start
            cell.scrollViewDidEndDragging(pages, willDecelerate: false)
            #expect(focused(pages)?.accessibilityLabel == "0")
        }

        @Test("A reused carousel configures its pages and delivers actions with the latest handlers")
        func reconfigure() async throws {
            let probe = GridSettingsProbe()
            let (window, cell, pages) = try await carousel(probe.environment)
            defer { window.isHidden = true }
            var taps: [Int] = []
            let path = IndexPath(item: 0, section: 0)
            cell.prepareForReuse()
            cell.collectionView(pages, performPrimaryActionForItemAt: path)
            cell.configure(page: FocusPage.self, count: 1, pageSize: CGSize(width: 200, height: 240)) { page, _ in
                page.accessibilityLabel = "updated"
            } onSelect: {
                taps.append($0)
            }
            cell.setVisible(true)
            cell.layoutIfNeeded()
            #expect(focused(pages)?.accessibilityLabel == "updated")
            cell.collectionView(pages, performPrimaryActionForItemAt: path)
            #expect(taps == [0])
        }

        @Test("Focus only the centered page and stop it when the screen disappears")
        func carouselLifecycle() async throws {
            let grid = PlateaController()
            var selected: Int?
            let notifications = NotificationCenter()
            try grid.register(Banner.self, cell: GridCarouselCell.self) { cell, _ in
                cell.environment.center = notifications
                cell.configure(page: TestPage.self, count: 3, pageSize: CGSize(width: 240, height: 320), top: 16) {
                    page, index in
                    page.accessibilityLabel = String(index)
                } onSelect: {
                    selected = $0
                }
            }
            let window = try testWindow(height: 844)
            try await window.showForTesting(grid)
            defer { window.isHidden = true }
            try grid.render([
                .init(id: "slider", layout: .fitted(estimatedHeight: 336), items: [Banner(slotID: "hero")])
            ])
            let view = grid.collectionView
            view.layoutIfNeeded()
            let path = IndexPath(item: 0, section: 0)
            let cell = try #require(view.cellForItem(at: path) as? GridCarouselCell)
            cell.layoutIfNeeded()
            let pages = try #require(cell.contentView.subviews.compactMap { $0 as? UICollectionView }.first)
            let center = try #require(pages.visibleCells.compactMap { $0 as? TestPage }.first { $0.focus.last == true })
            #expect(center.accessibilityLabel == "0")
            #expect(abs(center.center.x - pages.bounds.midX) < 1)
            #expect(pages.visibleCells.compactMap { $0 as? TestPage }.filter { $0.focus.last == true }.count == 1)
            cell.setNeedsLayout()
            cell.layoutIfNeeded()
            #expect(center.focus == [true])
            cell.collectionView(pages, didSelectItemAt: IndexPath(item: 7, section: 0))
            #expect(selected == nil)
            cell.collectionView(pages, performPrimaryActionForItemAt: IndexPath(item: 7, section: 0))
            #expect(selected == 1)
            grid.gridView.collectionView(view, didEndDisplaying: cell, forItemAt: path)
            #expect(center.focus == [true, false])
            let offset = pages.contentOffset
            center.advance()
            #expect(pages.contentOffset == offset)
            grid.gridView.collectionView(view, willDisplay: cell, forItemAt: path)
            cell.layoutIfNeeded()
            #expect(center.focus == [true, false, true])
            let scene = try #require(window.windowScene)
            notifications.post(name: UIScene.willDeactivateNotification, object: scene)
            #expect(center.focus.last == false)
            notifications.post(name: UIScene.didActivateNotification, object: scene)
            cell.layoutIfNeeded()
            #expect(center.focus.last == true)
        }
    }
#endif
