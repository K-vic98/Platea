// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

#if canImport(UIKit)
    import Testing
    import UIKit
    @testable import Platea

    @MainActor
    extension PlateaControllerTests {
        @Test func configurationReusesCellAndRoutesSelection() async throws {
            let grid = PlateaController()
            var selection: (String, Poster)?
            try grid.register(Poster.self, cell: UICollectionViewCell.self) { cell, model in
                cell.accessibilityLabel = model.title
            } onSelect: { event in
                selection = (event.sectionID, event.model)
            }
            let window = try testWindow(height: 844)
            try await window.showForTesting(grid)
            defer { window.isHidden = true }
            let path = IndexPath(item: 0, section: 0)
            let view = grid.collectionView
            let first = GridSection(id: "catalog", layout: catalog, items: [Poster("42")])
            try grid.render([first])
            view.layoutIfNeeded()
            let original = try #require(view.cellForItem(at: path))
            #expect(original.accessibilityLabel == "First")
            let updated = Poster("42", 42, "Second")
            try grid.render([.init(id: "catalog", layout: catalog, items: [updated])])
            for _ in 0..<50 where original.accessibilityLabel != updated.title {
                try await Task.sleep(for: .milliseconds(10))
                view.layoutIfNeeded()
            }
            #expect(original === view.cellForItem(at: path))
            #expect(original.accessibilityLabel == updated.title)
            #expect(throws: GridError.duplicateSection("catalog")) {
                try grid.render([first, first])
            }
            grid.gridView.collectionView(view, performPrimaryActionForItemAt: path)
            #expect(selection?.0 == "catalog")
            #expect(selection?.1 == updated)
        }

        @Test("Resizing cards while removing the paging section keeps both layout passes valid")
        func retiringSection() async throws {
            let grid = PlateaController()
            let host = try testWindow(height: 720)
            host.frame.size.width = 800
            try await host.showForTesting(grid)
            defer { host.isHidden = true }
            let view = grid.collectionView
            let first = IndexPath(item: 0, section: 0)
            func catalog(_ height: Int) -> GridSection {
                .init(
                    id: "catalog", layout: .grid(compact: 4, regular: 4, height: CGFloat(height)),
                    items: (0..<8).map { Poster(String($0), $0, "Height " + String(height)) })
            }
            let more = GridSection(id: "more", layout: .fullWidth(height: 54), items: [Poster("next")])
            let initial = try GridSnapshot([catalog(273), more])
            let removed = initial.slots[1][0]
            var resolved = false
            try grid.register(Poster.self, cell: UICollectionViewCell.self) { [weak grid] cell, model in
                cell.accessibilityLabel = model.title
                if model.slotID == "0", model.title == "Height 253", !resolved {
                    resolved = true
                    #expect(grid?.gridView.displayedSection("more")?.id == "more")
                    #expect(grid?.gridView.displayedModel(removed)?.slotID == "next")
                    #expect(
                        grid?.gridView.displayedSection("catalog")?.layout == .grid(compact: 4, regular: 4, height: 253)
                    )
                }
            }
            try grid.render(initial)
            view.layoutIfNeeded()
            try await eventually { view.cellForItem(at: first)?.accessibilityLabel == "Height 273" }
            grid.additionalSafeAreaInsets = .init(top: 0, left: 40, bottom: 0, right: 40)
            try grid.render([catalog(253)])
            view.layoutIfNeeded()
            try await eventually {
                view.numberOfSections == 1 && view.cellForItem(at: first)?.accessibilityLabel == "Height 253"
                    && view.layoutAttributesForItem(at: first)?.frame.height == 253
                    && grid.gridView.displayedSection("more") == nil
            }
            #expect(resolved)
            #expect(grid.gridView.displayedModel(removed) == nil)
        }
    }
#endif
