// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

#if canImport(UIKit)
    import Platea
    import Testing
    import UIKit

    @MainActor
    extension PlateaControllerTests {
        @Test("Resolve a queued scroll against the final section order")
        func scrollByPlacement() async throws {
            let grid = PlateaController()
            try grid.register(Poster.self, cell: UICollectionViewCell.self) { _, _ in }
            let window = try testWindow(height: 640)
            try await window.showForTesting(grid)
            defer { window.isHidden = true }
            let rows = (0..<50).map { Poster(String($0)) }
            let catalog = GridSection(id: "results", layout: .fullWidth(height: 76), items: rows)
            let lead = GridSection(id: "lead", layout: .fullWidth(height: 90), items: Array(rows.prefix(16)))
            let view = grid.collectionView
            try grid.render([catalog])
            view.layoutIfNeeded()
            #expect(!grid.scroll(toSection: "absent"))
            #expect(!grid.scroll(toSection: "results", slotID: "absent"))
            try grid.render([lead, catalog], animated: true)
            try grid.render([catalog, lead])
            #expect(grid.scroll(toSection: "results", slotID: "25", animated: false))
            try await settle { view.indexPathsForVisibleItems.contains(IndexPath(item: 25, section: 0)) }
            try grid.render([lead, catalog], animated: true)
            try grid.render([lead, catalog])
            #expect(grid.scroll(toSection: "results", slotID: "32", animated: false))
            try await settle { view.indexPathsForVisibleItems.contains(IndexPath(item: 32, section: 1)) }
            try grid.render([catalog, lead])
            #expect(grid.scroll(toSection: "lead", animated: false))
            try await settle { view.indexPathsForVisibleItems.contains(IndexPath(item: 0, section: 1)) }
        }
    }
#endif
