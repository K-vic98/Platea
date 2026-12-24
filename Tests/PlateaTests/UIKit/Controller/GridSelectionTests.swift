// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

#if canImport(UIKit)
    import Testing
    import UIKit
    @testable import Platea

    @MainActor
    extension PlateaControllerTests {
        @Test("Activation uses one logical snapshot even when the action payload changes without a redraw")
        func selectionSnapshot() async throws {
            struct Movie: Sendable { let route: String }
            typealias Card = GridItemAdapter<Movie, String>
            let grid = PlateaController()
            var selections: [GridSelection<Card>] = []
            var configurations = 0
            try grid.register(Card.self, cell: UICollectionViewCell.self) { _, _ in
                configurations += 1
            } onSelect: { selection in
                selections.append(selection)
            }
            let window = try testWindow(height: 800)
            try await window.showForTesting(grid)
            defer { window.isHidden = true }
            let view = grid.collectionView
            func show(_ route: String, moved: Bool) throws {
                let item = Card(Movie(route: route), slotID: "featured", content: "Title")
                let other = Card(Movie(route: "other"), slotID: "other", content: "Other")
                try grid.render([
                    .init(id: "empty", layout: .list, items: []),
                    .init(id: "top", layout: .list, items: moved ? [] : [item]),
                    .init(id: "films", layout: .list, items: moved ? [item, other] : [other, item]),
                ])
                view.layoutIfNeeded()
            }
            let original = IndexPath(item: 1, section: 1)
            try show("old", moved: false)
            try await eventually { view.cellForItem(at: original) != nil }
            let before = configurations
            grid.gridView.collectionView(view, performPrimaryActionForItemAt: original)
            try show("new", moved: false)
            grid.gridView.collectionView(view, performPrimaryActionForItemAt: original)
            #expect(configurations == before)
            #expect(selections.map { $0.model.value.route } == ["old", "new"])
            try show("next", moved: true)
            try await eventually { view.numberOfSections == 1 }
            grid.gridView.collectionView(view, performPrimaryActionForItemAt: original)
            grid.gridView.collectionView(view, performPrimaryActionForItemAt: .init(item: 0, section: 0))
            #expect(selections.map(\.sectionID) == ["films", "films", "films"])
            #expect(selections.map(\.slotID) == ["featured", "featured", "featured"])
            #expect(selections.map(\.sectionIndex) == [1, 1, 0])
            #expect(selections.map(\.itemIndex) == [1, 1, 0])
            #expect(selections.map { $0.model.value.route } == ["old", "new", "next"])
        }

        @Test("An activation during an insert uses the active order until the pending snapshot takes over")
        func pendingSelection() async throws {
            let grid = PlateaController()
            grid.gridView.environment.accessibility = { GridAccessibility() }
            var taps: [GridSelection<Poster>] = []
            try grid.register(Poster.self, cell: UICollectionViewCell.self) { cell, item in
                cell.accessibilityLabel = item.title
            } onSelect: { selection in
                taps.append(selection)
            }
            let window = try testWindow(height: 640)
            try await window.showForTesting(grid)
            defer { window.isHidden = true }
            let view = grid.collectionView
            let first = IndexPath(item: 0, section: 0)
            let second = IndexPath(item: 1, section: 0)
            let active = Poster("same", 1, "Active")
            let pending = Poster("same", 2, "Pending")
            try grid.render([.init(id: "films", layout: .list, items: [active])])
            try await eventually { view.cellForItem(at: first)?.accessibilityLabel == "Active" }

            try grid.render([.init(id: "films", layout: .list, items: [Poster("lead"), active])], animated: true)
            try grid.render([.init(id: "films", layout: .list, items: [pending])])
            grid.gridView.collectionView(view, performPrimaryActionForItemAt: second)
            try await eventually { view.cellForItem(at: first)?.accessibilityLabel == "Pending" }
            grid.gridView.collectionView(view, performPrimaryActionForItemAt: first)

            #expect(taps.map(\.slotID) == ["same", "same"])
            #expect(taps.map(\.itemIndex) == [1, 0])
            #expect(taps.map(\.model) == [active, pending])
        }
    }
#endif
