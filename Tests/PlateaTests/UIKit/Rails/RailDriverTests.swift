// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

#if canImport(UIKit)
    import Platea
    import Testing
    import UIKit

    @MainActor
    extension PlateaControllerTests {
        @Test("Removing the saved leading card reports the first replacement and keeps it through reordering")
        func removedRailAnchor() throws {
            let row = GridLoopingRailCell(frame: CGRect(x: 0, y: 0, width: 240, height: 100))
            let registration = UICollectionView.CellRegistration<UICollectionViewCell, Poster> { _, _, _ in }
            var leading: [String] = []
            func show(_ ids: [String], anchor: String? = nil) {
                row.configure(
                    items: ids.map { Poster($0) }, width: 100, spacing: .init(horizontalInset: 16, itemGap: 8),
                    repetition: .forward, registration: registration, leadingSlotID: anchor,
                    onLeadingChange: { leading.append($0) }, onSelect: { _ in })
                row.layoutIfNeeded()
            }
            show(["a", "b", "c"], anchor: "b")
            let view = try #require(row.contentView.subviews.compactMap { $0 as? UICollectionView }.first)
            #expect(view.contentOffset.x == 108)
            show(["c", "a"])
            #expect(view.contentOffset.x == 0)
            show(["a", "c"])
            #expect(view.contentOffset.x == 108)
            #expect(leading == ["c"])
        }

        @Test("A wide gap cannot keep a fully scrolled-off card as the leading slot of a looping row")
        func leadingAfterGap() throws {
            let row = GridLoopingRailCell(frame: CGRect(x: 0, y: 0, width: 160, height: 100))
            let cards = [Poster("a"), Poster("b"), Poster("c")]
            let registration = UICollectionView.CellRegistration<UICollectionViewCell, Poster> { cell, _, item in
                cell.accessibilityLabel = item.slotID
            }
            var leading: [String] = []
            row.configure(
                items: cards, width: 40, spacing: .init(horizontalInset: 8, itemGap: 100), registration: registration,
                onLeadingChange: { leading.append($0) }, onSelect: { _ in })
            row.layoutIfNeeded()
            let view = try #require(row.contentView.subviews.compactMap { $0 as? UICollectionView }.first)
            let start = view.contentOffset.x
            try #require(start > 0)
            view.contentOffset.x = start + 60
            view.layoutIfNeeded()
            try #require(view.visibleCells.compactMap(\.accessibilityLabel) == ["b"])
            #expect(leading == ["a", "b"])
            row.frame.size.width = 60
            row.layoutIfNeeded()
            view.contentOffset.x += 80
            view.layoutIfNeeded()
            try #require(view.visibleCells.isEmpty)
            #expect(leading == ["a", "b"])
        }

        @Test("A finite row with a wider card never wraps its leading slot at the end")
        func narrowRail() throws {
            let row = GridLoopingRailCell(frame: CGRect(x: 0, y: 0, width: 140, height: 210))
            let registration = UICollectionView.CellRegistration<UICollectionViewCell, Poster> { cell, _, item in
                cell.accessibilityLabel = item.slotID
            }
            var leading = ""
            row.configure(
                items: [Poster("a"), Poster("b"), Poster("c")], width: 320,
                spacing: .zero, repetition: .finite, registration: registration,
                onLeadingChange: { leading = $0 }, onSelect: { _ in })
            row.layoutIfNeeded()
            let inner = try #require(row.contentView.subviews.compactMap { $0 as? UICollectionView }.first)
            inner.contentOffset.x = 170
            inner.layoutIfNeeded()
            try #require(inner.indexPathsForVisibleItems.map(\.item) == [0])
            #expect(leading == "a")
            inner.contentOffset.x = 200
            inner.layoutIfNeeded()
            #expect(leading == "b")
            inner.contentOffset.x = inner.contentSize.width - inner.bounds.width
            inner.layoutIfNeeded()
            let atEnd = inner.indexPathsForVisibleItems.map(\.item)
            try #require(atEnd == [2])
            #expect(leading == "c")
        }
    }
#endif
