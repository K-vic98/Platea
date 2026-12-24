// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

#if canImport(UIKit)
    import Testing
    import UIKit
    @testable import Platea

    @MainActor
    extension PlateaControllerTests {
        @Test("Registration fails before taking ownership of a screen and preserves existing factories")
        func layoutRegistration() throws {
            let grid = PlateaController()
            try grid.register(Poster.self, cell: UICollectionViewCell.self) { _, _ in }
            let section = GridSection(id: "films", layout: .custom("media"), items: [Poster("one")])
            #expect(throws: GridError.unregistered("layout:media")) { try grid.render([section]) }
            #expect(!grid.isViewLoaded)
            func install(_ key: String) throws {
                try grid.registerLayout(key) { context in
                    .list(using: .init(appearance: .plain), layoutEnvironment: context.environment)
                }
            }
            #expect(throws: GridError.invalidLayout("")) { try install("") }
            try install("media")
            #expect(throws: GridError.alreadyRegistered("layout:media")) { try install("media") }
            func header(_ height: NSCollectionLayoutDimension) throws {
                try grid.registerBoundary(.header, in: "films", view: ShelfLabel.self, height: height) {
                    _, _ in
                }
            }
            #expect(throws: GridError.invalidLayout("films")) { try header(.absolute(0)) }
            #expect(throws: GridError.invalidLayout("films")) { try header(.fractionalWidth(1)) }
            #expect(throws: GridError.invalidLayout("films")) { try header(.estimated(1_000_001)) }
            try header(.estimated(42))
            #expect(throws: GridError.alreadyRegistered("Platea.header:films")) { try header(.absolute(42)) }
            try grid.registerBackground(UICollectionReusableView.self, in: "films")
            #expect(throws: GridError.alreadyRegistered("Platea.background:films")) {
                try grid.registerBackground(UICollectionReusableView.self, in: "films")
            }
            try grid.render([section])
            let invalid = GridSection(id: "films", layout: .custom("missing"), items: [Poster("two")])
            #expect(throws: GridError.unregistered("layout:missing")) { try grid.render([invalid]) }
            #expect(grid.scroll(toSection: "films", slotID: "one", animated: false))
        }

        @Test("Native boundary views refresh retained content, including count and model-only edits")
        func customSection() async throws {
            let grid = PlateaController()
            let window = try testWindow(height: 700)
            try await window.showForTesting(grid)
            defer { window.isHidden = true }
            var calls: [String] = []
            var counts: [Int] = []
            let registered = try grid.registerLayout("media") { context in
                #expect(context.sectionID == "films" && context.spacing == .zero)
                counts.append(context.itemCount)
                let section = NSCollectionLayoutSection.list(
                    using: .init(appearance: .plain), layoutEnvironment: context.environment)
                section.visibleItemsInvalidationHandler = { _, _, _ in calls.append("native") }
                return section
            }
            #expect(registered == .custom("media"))
            grid.onVisibleItemsChange(in: "films") { _, _, _, _ in calls.append("effect") }
            try grid.register(Poster.self, cell: UICollectionViewCell.self) { _, _ in }
            try grid.registerBoundary(.header, in: "films", view: ShelfLabel.self, height: .absolute(40), pinned: true)
            {
                label, section in label.accessibilityLabel = (section.items.first as? Poster)?.title
            }
            try grid.registerBoundary(.footer, in: "films", view: ShelfLabel.self, height: .estimated(40)) {
                label, section in label.accessibilityLabel = "\(section.items.count)"
            }
            try grid.registerBackground(ShelfLabel.self, in: "films")
            let view = grid.collectionView
            func show(_ titles: [String]) throws {
                let items = titles.enumerated().map { Poster(String($0.offset), 1, $0.element) }
                try grid.render([GridSection(id: "films", layout: registered, items: items, spacing: .zero)])
                view.layoutIfNeeded()
            }
            func label(_ edge: String) -> String? {
                view.visibleSupplementaryViews(ofKind: "Platea.\(edge):films").first?.accessibilityLabel
            }
            try show(["One"])
            try await eventually { label("header") == "One" && label("footer") == "1" }
            #expect(calls.suffix(2) == ["native", "effect"])
            #expect(
                view.collectionViewLayout.layoutAttributesForDecorationView(
                    ofKind: "Platea.background:films", at: .init(item: 0, section: 0)) != nil)
            try show(["Updated"])
            try await eventually { label("header") == "Updated" }
            try show(["Two", "More"])
            try await eventually { label("footer") == "2" && counts.last == 2 }
            grid.onVisibleItemsChange(in: "films", perform: nil)
            try show([])
            try await eventually { view.numberOfSections == 0 }
        }

        @Test("Headers follow their section IDs through a reorder and simultaneous model edits")
        func reorderedHeaders() async throws {
            let grid = PlateaController()
            try grid.register(Poster.self, cell: UICollectionViewCell.self) { _, _ in }
            let ids = ["films", "films:recent"]
            for id in ids {
                try grid.registerBoundary(.header, in: id, view: ShelfLabel.self, height: .absolute(40)) {
                    label, section in
                    #expect(section.id == id)
                    label.accessibilityLabel = (section.items.first as? Poster)?.title
                }
            }
            let window = try testWindow(height: 700)
            try await window.showForTesting(grid)
            defer { window.isHidden = true }
            let view = grid.collectionView
            func show(_ order: [String], revision: String) async throws {
                try grid.render(
                    order.map { id in
                        GridSection(id: id, layout: .fullWidth(height: 80), items: [Poster("one", 1, id + revision)])
                    })
                view.layoutIfNeeded()
                try await eventually {
                    order.enumerated().allSatisfy { index, id in
                        let header = view.supplementaryView(
                            forElementKind: "Platea.header:" + id, at: IndexPath(item: 0, section: index))
                        return header?.accessibilityLabel == id + revision
                    }
                }
            }
            try await show(ids, revision: "1")
            try await show(ids.reversed(), revision: "2")
        }
    }
#endif
