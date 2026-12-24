// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

#if canImport(UIKit)
    import Platea
    import Testing
    import UIKit

    @MainActor
    extension PlateaControllerTests {
        @Test("An explicit first load uses the viewport and never replaces an empty state, content or a skeleton")
        func firstLoad() async throws {
            let grid = PlateaController()
            try grid.register(Poster.self, cell: UICollectionViewCell.self) { _, _ in }
            let view = grid.collectionView
            let background = UIView()
            view.backgroundView = background
            let window = try testWindow(height: 620)
            try await window.showForTesting(grid)
            defer { window.isHidden = true }
            func spinner() -> UIActivityIndicatorView? {
                view.subviews.compactMap { $0 as? UIActivityIndicatorView }.first
            }
            try grid.render([])
            #expect(!grid.isLoading && grid.loadingIndicator == nil)
            #expect(spinner() == nil)
            grid.isLoading = true
            view.layoutIfNeeded()
            let system = try #require(spinner())
            #expect(system.isAnimating)
            #expect(abs(system.center.x - view.bounds.midX) < 1)
            #expect(abs(system.center.y - view.bounds.midY) < 1)
            let custom = UILabel()
            custom.text = "Loading coffee"
            grid.loadingIndicator = custom
            grid.isLoading = true
            view.layoutIfNeeded()
            #expect(grid.loadingIndicator === custom)
            #expect(!system.isAnimating && system.superview == nil)
            #expect(custom.superview === view && custom.bounds.width > 0)
            let cards = GridSection(id: "coffee", layout: .list, items: [Poster("placeholder")])
            try grid.render([cards])
            try await eventually { custom.superview == nil }
            #expect(view.numberOfItems(inSection: 0) == 1)
            grid.isLoading = false
            grid.isLoading = true
            #expect(custom.superview == nil && grid.isLoading)
            try grid.render([])
            try await eventually { custom.superview === view }
            grid.loadingIndicator = nil
            #expect(spinner() === system && system.isAnimating)
            grid.isLoading = false
            #expect(!system.isAnimating && system.superview == nil)
            #expect(view.backgroundView === background)
            let other = UIView()
            other.addSubview(custom)
            grid.loadingIndicator = custom
            grid.isLoading = true
            #expect(custom.superview === other)
        }
    }
#endif
