// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

import Foundation
import Testing

@testable import Platea

extension PlateaTests {
    @Test("Adaptive poster columns honor the regular landscape override and the section spacing")
    func posterColumns() throws {
        let layout = GridLayout.posters(compact: 1, regular: 2, landscape: 3, aspectRatio: 1.3)
        let spacing = GridSpacing(horizontalInset: 16, itemGap: 16)
        #expect(layout.itemWidth(in: 844, regular: false, landscape: true, spacing: spacing) == 812)
        #expect(layout.itemWidth(in: 844, regular: true, spacing: spacing) == 398)
        #expect(layout.itemWidth(in: 844, regular: true, landscape: true, spacing: spacing) == 260)
        let standard = GridLayout.posters(compact: 1, regular: 2, aspectRatio: 1.3)
        #expect(standard.itemWidth(in: 844, regular: true, landscape: true, spacing: spacing) == 398)
        func plan(_ layout: GridLayout) throws -> GridSnapshot {
            try GridSnapshot([.init(id: "films", layout: layout, items: [Poster("one")])])
        }
        let before = try plan(standard)
        let update = try plan(layout).update(from: before)
        #expect(update?.invalidatesLayout == true)
        #expect(update?.changedItems == [])
    }

    @Test("Poster snapshots and width calculations share inclusive aspect ratio limits")
    func posterRatioLimits() throws {
        let minimum: CGFloat = 0.000001
        let maximum: CGFloat = 1_000_000
        for ratio in [minimum, maximum] {
            let layout = GridLayout.posters(compact: 2, regular: 3, aspectRatio: ratio)
            let section = GridSection(id: "posters", layout: layout, items: [Poster("one")])
            #expect(try GridSnapshot([section]).itemCount == 1)
            #expect(layout.itemWidth(in: 400, regular: false) == 180)
        }
        for ratio in [minimum.nextDown, maximum.nextUp, -1, .nan] {
            let layout = GridLayout.posters(compact: 2, regular: 3, aspectRatio: ratio)
            invalidLayout(layout: layout)
            #expect(layout.itemWidth(in: 400, regular: false) == nil)
        }
    }

    @Test("Rails default to continuous scrolling and distinguish viewport, group and centered paging")
    func scrollingOptions() {
        let standard = GridLayout.rail(width: 128, height: 190)
        let paged = GridLayout.rail(width: 128, height: 190, scrolling: .groupPaging)
        #expect(standard == .rail(width: 128, height: 190, scrolling: .continuous))
        #expect(paged != .rail(width: 128, height: 190, scrolling: .paging))
        #expect(paged != .rail(width: 128, height: 190, scrolling: .groupPagingCentered))
    }

    @Test("Custom geometry is keyed, portable and recalculated when its inputs change")
    func customGeometry() throws {
        func plan(_ key: String, _ items: [String]) throws -> GridSnapshot {
            try GridSnapshot([GridSection(id: "shelf", layout: .custom(key), items: items.map { Poster($0) })])
        }
        let first = try plan("media", ["a"])
        let sameLayout = try plan("media", ["a"])
        #expect(first == sameLayout)
        #expect(GridLayout.custom("media").itemWidth(in: 500, regular: true) == nil)
        #expect(try plan("media", ["a", "b"]).update(from: first)?.invalidatesLayout == true)
        #expect(try plan("media", ["b"]).update(from: first)?.invalidatesLayout == false)
        #expect(try plan("feature", ["a"]).update(from: first)?.invalidatesLayout == true)
        #expect(throws: GridError.invalidLayout("shelf")) { try plan("", ["a"]) }
        #expect(try plan("", []).sections.isEmpty)
    }

    @Test("Check grid sizing, landscape columns, defaults and explicit spacing")
    func sizing() throws {
        let grid = GridLayout.grid(compact: 2, regular: 4, height: 220, landscape: 6)
        #expect(GridSpacing.zero.columnWidth(in: 320, columns: 0) == nil)
        #expect(GridSpacing.zero.columnWidth(in: 0, columns: 1) == nil)
        #expect(GridSpacing.zero.columnWidth(in: .nan, columns: 1) == nil)
        #expect(GridSpacing(itemGap: -1).columnWidth(in: 320, columns: 1) == nil)
        #expect(catalog.itemWidth(in: 640, regular: true, landscape: true) == 568.0 / 6)
        #expect(grid.itemWidth(in: 390, regular: false) == 175)
        #expect(grid.itemWidth(in: 390, regular: false, landscape: true) == 175)
        #expect(grid.itemWidth(in: 800, regular: true) == 186)
        #expect(grid.itemWidth(in: 900, regular: true, landscape: true) == 138)
        #expect(grid.itemWidth(in: 40, regular: false) == nil)
        #expect(grid.itemWidth(in: .nan, regular: false) == nil)
        #expect(grid.itemWidth(in: 400, regular: false, spacing: .zero) == 200)
        #expect(rail.itemWidth(in: 320, regular: false) == 128)
        #expect(rail.itemWidth(in: 100, regular: true) == 128)
        #expect(rail.itemWidth(in: 0, regular: true) == nil)
        #expect(GridLayout.loopingGrid(columns: 1, height: 1).itemWidth(in: 100, regular: false) == 68)
        #expect(GridLayout.list.itemWidth(in: 320, regular: true) == 320)
        #expect(GridLayout.fitted(estimatedHeight: 50).defaultSpacing == .zero)
        #expect(GridLayout.fullWidth(height: 52).itemWidth(in: 320, regular: true) == 288)
        let posters = GridLayout.posters(compact: 3, regular: 6, aspectRatio: 0.75)
        #expect(posters.itemWidth(in: 360, regular: false) == 104)
        #expect(posters.itemWidth(in: 360, regular: true) == 48)
    }
}
