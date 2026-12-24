// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

import Foundation
import Testing

@testable import Platea

extension PlateaTests {
    @Test(
        "Reject invalid dimensions",
        arguments: [
            GridLayout.grid(compact: 2, regular: 1, height: 3, landscape: 0),
            .grid(compact: 1, regular: 0, height: 3), .grid(compact: 1, regular: 1, height: .infinity),
            .grid(compact: 1, regular: 1, height: 0),
            .grid(compact: 1, regular: 0, height: 14, landscape: 2),
            .fitted(estimatedHeight: .nan), .fullWidth(height: 0), .fullWidth(height: .infinity),
            .loopingGrid(columns: 0, height: 100), .loopingGrid(columns: 65, height: 100),
            .loopingGrid(columns: 2, height: .infinity), .loopingGrid(columns: 2, height: 0.9),
            .rail(width: .infinity, height: 1), .rail(width: 0, height: 1),
            .rail(width: 1, height: .infinity), .rail(width: 1, height: 0),
            .posters(compact: 1, regular: 2, landscape: 0, aspectRatio: 1),
            .posters(compact: 1, regular: 2, landscape: -1, aspectRatio: 1),
            .posters(compact: 1, regular: 0, landscape: 3, aspectRatio: 1),
            .posters(compact: 0, regular: 2, aspectRatio: 1), .posters(compact: 1, regular: 0, aspectRatio: 1),
            .posters(compact: 2, regular: 3, aspectRatio: 0), .posters(compact: 2, regular: 3, aspectRatio: .infinity),
        ])
    func invalidLayout(layout: GridLayout) {
        #expect(throws: GridError.invalidLayout("bad")) {
            try GridSnapshot([.init(id: "bad", layout: layout, items: [Poster("a")])])
        }
    }

    @Test("Extreme finite sizes cannot enter built-in layouts or measurement")
    func extremeGeometry() throws {
        let huge = CGFloat.greatestFiniteMagnitude
        let tiny = CGFloat.leastNormalMagnitude
        let invalid: [GridLayout] = [
            .posters(compact: 1, regular: 2, aspectRatio: tiny),
            .posters(compact: 1, regular: 2, aspectRatio: huge),
            .posters(compact: 1, regular: 2, landscape: Int.max, aspectRatio: 1),
            .grid(compact: Int.max, regular: 1, height: 44),
            .grid(compact: 1, regular: 1025, height: 44),
            .grid(compact: 1, regular: 2, height: huge),
            .rail(width: huge, height: 1), .rail(width: 1, height: tiny),
            .fitted(estimatedHeight: huge), .fullWidth(height: tiny),
            .loopingGrid(columns: 2, height: huge),
        ]
        for layout in invalid {
            invalidLayout(layout: layout)
            #expect(layout.itemWidth(in: 390, regular: false) == nil)
        }
        let invalidSpacing = GridSpacing(rowGap: huge)
        #expect(throws: GridError.invalidLayout("row")) {
            try GridSnapshot([.init(id: "row", layout: .list, items: [Poster("a")], spacing: invalidSpacing)])
        }
        #expect(GridSpacing.zero.columnWidth(in: huge, columns: 1) == nil)
        #expect(GridSpacing.zero.columnWidth(in: 390, columns: Int.max) == nil)
        #expect(GridSpacing.zero.columnWidth(in: 1024, columns: 1024) == 1)
        #expect(GridLayout.fullWidth(height: 1_000_000).valid)
        #expect(GridSpacing(itemGap: 1_000_000).valid)
        #expect(GridSpacing(bottomInset: .nan).valid == false)
        #expect(rail.itemWidth(in: huge, regular: false) == nil)
    }
}
