// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

#if canImport(UIKit)
    import Testing
    import UIKit
    @testable import Platea

    @MainActor
    extension PlateaControllerTests {
        func carousel(
            _ environment: GridEnvironment, delay: TimeInterval? = nil, pauseFirst: Bool = false
        ) async throws -> (UIWindow, GridCarouselCell, UICollectionView) {
            let window = try testWindow(height: 700)
            let host = UIViewController()
            try await window.showForTesting(host)
            let cell = GridCarouselCell(frame: CGRect(x: 0, y: 120, width: 360, height: 240))
            cell.environment = environment
            cell.configure(
                page: FocusPage.self, count: 3, pageSize: CGSize(width: 200, height: 240),
                autoAdvance: delay, adjacentAlpha: 0.4
            ) { page, index in
                page.accessibilityLabel = String(index)
                page.pauseOnFocus = pauseFirst && index == 0
            } onSelect: { _ in
            }
            host.view.addSubview(cell)
            cell.setVisible(true)
            cell.layoutIfNeeded()
            let pages = try #require(cell.contentView.subviews.compactMap { $0 as? UICollectionView }.first)
            return (window, cell, pages)
        }

        func focused(_ pages: UICollectionView) -> FocusPage? {
            pages.visibleCells.compactMap { $0 as? FocusPage }.first { $0.ownsFocus }
        }
    }
#endif
