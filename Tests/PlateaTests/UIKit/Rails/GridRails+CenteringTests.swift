// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

#if canImport(UIKit)
    import Testing
    import UIKit
    @testable import Platea

    @MainActor
    extension PlateaControllerTests {
        @Test("A centered rail keeps its slot when only horizontal safe area insets change", arguments: [false, true])
        func railSafeArea(rtl: Bool) async throws {
            let grid = PlateaController()
            grid.preservesRailPositions = true
            let window = try testWindow(height: 730)
            window.frame.size.width = 800
            let view = grid.collectionView
            view.semanticContentAttribute = rtl ? .forceRightToLeft : .forceLeftToRight
            try await window.showForTesting(grid)
            defer { window.isHidden = true }
            #expect(view.effectiveUserInterfaceLayoutDirection == (rtl ? .rightToLeft : .leftToRight))
            try grid.register(Poster.self, cell: UICollectionViewCell.self) { _, _ in }
            let layout = GridLayout.rail(width: 112, height: 186, scrolling: .groupPagingCentered)
            try grid.render([.init(id: "row", layout: layout, items: (0..<14).map { Poster(String($0)) })])
            try await eventually { grid.visibleCell(in: "row", slotID: "0") != nil }
            view.scrollToItem(at: .init(item: 6, section: 0), at: .centeredHorizontally, animated: false)
            try await eventually { grid.railPositions["row"] == "6" }
            func check(left: CGFloat, right: CGFloat) async throws {
                grid.additionalSafeAreaInsets = .init(top: 0, left: left, bottom: 0, right: right)
                view.layoutIfNeeded()
                try await eventually {
                    let safe = view.safeAreaLayoutGuide.layoutFrame
                    guard abs(safe.width - (800 - left - right)) < 1,
                        let card = grid.visibleCell(in: "row", slotID: "6")
                    else { return false }
                    return abs(card.convert(card.bounds, to: view).midX - safe.midX) < 1
                        && grid.railPositions["row"] == "6"
                }
            }
            try await check(left: 0, right: 0)
            try await check(left: 140, right: 140)
            try await check(left: 80, right: 0)
            try await check(left: 0, right: 80)
            try await check(left: 0, right: 0)
        }

        @Test("Resizing a centered rail must not record a neighbor using the previous offset")
        func centeredResize() async throws {
            let grid = PlateaController()
            grid.preservesRailPositions = true
            let window = try testWindow(height: 690)
            try await window.showForTesting(grid)
            defer { window.isHidden = true }
            try grid.register(Poster.self, cell: UICollectionViewCell.self) { _, _ in }
            let view = grid.collectionView
            let items = (0..<8).map { Poster(String($0)) }
            try grid.render([
                GridSection(
                    id: "row", layout: .rail(width: 128, height: 190, scrolling: .groupPagingCentered), items: items)
            ])
            try await eventually { grid.visibleCell(in: "row", slotID: "0") != nil }
            view.scrollToItem(at: .init(item: 3, section: 0), at: .centeredHorizontally, animated: false)
            try await eventually { grid.railPositions["row"] == "3" }
            for width: CGFloat in [760, 390] {
                window.frame.size.width = width
                window.layoutIfNeeded()
                try await eventually {
                    guard view.bounds.width == width, let card = grid.visibleCell(in: "row", slotID: "3")
                    else { return false }
                    return abs(card.convert(card.bounds, to: view).midX - view.bounds.midX) < 1
                }
                #expect(grid.railPositions["row"] == "3")
            }
        }

        @Test("Centered paging restores by identity while effects respond to Reduce Motion")
        func centeredPaging() async throws {
            let grid = PlateaController()
            let probe = GridSettingsProbe()
            grid.gridView.environment = probe.environment
            grid.preservesRailPositions = true
            let window = try testWindow(height: 690)
            try await window.showForTesting(grid)
            defer { window.isHidden = true }
            try grid.register(Poster.self, cell: UICollectionViewCell.self) { _, _ in }
            var reduced: Bool?
            grid.onVisibleItemsChange(in: "row") { items, _, _, motion in
                reduced = motion
                for item in items { item.alpha = motion ? 1 : 0.8 }
            }
            let view = grid.collectionView
            var cards = (0..<20).map { Poster(String($0)) }
            func show() throws {
                try grid.render([
                    GridSection(
                        id: "row", layout: .rail(width: 128, height: 190, scrolling: .groupPagingCentered), items: cards
                    )
                ])
                view.layoutIfNeeded()
            }
            try show()
            try await eventually { reduced == false }
            view.scrollToItem(at: .init(item: 7, section: 0), at: .centeredHorizontally, animated: false)
            try await eventually { grid.railPositions["row"] == "7" }
            probe.settings.reduceMotion = true
            probe.send(UIAccessibility.reduceMotionStatusDidChangeNotification)
            try await eventually { reduced == true }
            #expect(grid.visibleCell(in: "row", slotID: "7")?.alpha == 1)
            cards.insert(Poster("new"), at: 0)
            try show()
            try await eventually {
                guard let card = grid.visibleCell(in: "row", slotID: "7") else { return false }
                return abs(card.convert(card.bounds, to: view).midX - view.bounds.midX) < 1
            }
            #expect(grid.railPositions["row"] == "7")
            #expect(GridRailScrolling.continuousGroupLeadingBoundary.behavior == .continuousGroupLeadingBoundary)
            #expect(GridRailScrolling.paging.behavior == .paging)
        }
    }
#endif
