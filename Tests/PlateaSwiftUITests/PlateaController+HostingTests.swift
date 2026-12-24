// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

#if canImport(UIKit)
    import Platea
    import PlateaSwiftUI
    import SwiftUI
    import Testing
    import UIKit

    @MainActor
    extension PlateaControllerTests {
        @Test("A hosted row reports its position in the same snapshot as its model")
        func hostedSelection() async throws {
            let grid = PlateaController()
            var selected: GridSelection<Poster>?
            try grid.registerHosting(Poster.self) { item in
                Text(item.title)
            } onSelect: { selection in
                selected = selection
            }
            let window = try testWindow(height: 480)
            try await window.showForTesting(grid)
            defer { window.isHidden = true }
            let item = Poster("last")
            try grid.render([.init(id: "row", layout: .list, items: [Poster("first"), item])])
            let path = IndexPath(item: 1, section: 0)
            let view = grid.collectionView
            try await settle { view.cellForItem(at: path) != nil }
            grid.gridView.collectionView(view, performPrimaryActionForItemAt: path)
            #expect(selected?.sectionID == "row")
            #expect(selected?.slotID == item.slotID)
            #expect(selected?.itemIndex == 1)
            #expect(selected?.model == item)
        }
    }
#endif
