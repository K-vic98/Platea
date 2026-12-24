// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

import Foundation
import Testing

@testable import Platea

extension PlateaTests {
    @Test("A bounded repeat preserves every column and partial row through ten thousand crossings")
    func boundedCycles() throws {
        for (count, columns) in [(2, 1), (5, 2), (7, 6), (24, 6), (97, 2)] {
            let loop = try #require(LoopWindow(count: count, lanes: columns, stride: 100, viewport: 641))
            let length = loop.capacity
            let origin = CGFloat(loop.margin) * 100 + 11.25
            let crossing = origin + CGFloat(loop.period) * 100
            #expect(loop.shift(at: origin, stride: 100, bidirectional: true) == 0)
            #expect(loop.shift(at: 0, stride: 100, bidirectional: false) == 0)
            #expect(loop.shift(at: 0, stride: 100, bidirectional: true) == CGFloat(loop.period) * 100)
            var cursor = origin
            var aligned = true
            for turn in 0..<10_000 {
                cursor += CGFloat(loop.period) * 100
                let before = Int(cursor / 100) * columns + turn % columns
                cursor += loop.shift(at: cursor, stride: 100, bidirectional: true)
                let after = Int(cursor / 100) * columns + turn % columns
                aligned =
                    aligned && cursor == origin && before < length
                    && loop.shift(at: cursor, stride: 100, bidirectional: true) == 0
                    && loop.logicalIndex(before) == loop.logicalIndex(after)
            }
            #expect(aligned && loop.capacity == length)
            #expect(crossing + 641 < CGFloat(length / columns) * 100)
        }
        #expect(LoopWindow(count: 1, lanes: 1, stride: 1, viewport: 20) == nil)
        #expect(LoopWindow(count: 2, lanes: 1, stride: 1, viewport: 2000) == nil)
    }

    @Test("The forward window shifts exactly at the trailing boundary and never at the leading edge")
    func forwardBoundary() throws {
        let grid = try #require(LoopWindow(count: 5, lanes: 2, stride: 100, viewport: 641))
        // Seven visible rows plus two spare rows. Five rows realign both columns.
        #expect(grid.margin == 9)
        #expect(grid.period == 20)
        #expect(grid.capacity == 112)
        #expect(grid.logicalIndex(7) == 2)
        #expect(grid.shift(at: -0.5, stride: 100, bidirectional: false) == 0)
        #expect(grid.shift(at: 899.5, stride: 100, bidirectional: true) == 2000)
        #expect(grid.shift(at: 900, stride: 100, bidirectional: true) == 0)
        #expect(grid.shift(at: 2899.5, stride: 100, bidirectional: false) == 0)
        #expect(grid.shift(at: 2900, stride: 100, bidirectional: false) == -2000)
        let shelf = try #require(LoopWindow(count: 2, lanes: 1, stride: 1, viewport: 1))
        #expect(shelf.period == 6)
        #expect(shelf.capacity == 18)
    }

    @Test("Signed positions wrap into the original items, including the smallest integer")
    func signedLoopIndices() throws {
        let loop = try #require(LoopWindow(count: 3, lanes: 1, stride: 100, viewport: 320))
        #expect(loop.logicalIndex(-1) == 2)
        #expect(loop.logicalIndex(-5) == 1)
        #expect(loop.logicalIndex(-6) == 0)
        #expect(loop.logicalIndex(Int.min) == 1)
        #expect(loop.logicalIndex(Int.max) == 1)
    }

    @Test("Invalid scroll geometry cannot produce a shift")
    func invalidLoopShift() throws {
        let loop = try #require(LoopWindow(count: 2, lanes: 1, stride: 1, viewport: 1))
        #expect(loop.shift(at: 0, stride: 1, bidirectional: true) == 6)
        for offset in [CGFloat.infinity, -.infinity, .nan] {
            #expect(loop.shift(at: offset, stride: 1, bidirectional: true) == 0)
        }
        for step in [CGFloat.greatestFiniteMagnitude, .infinity, .nan, -1, 0, 0.5] {
            #expect(loop.shift(at: 0, stride: step, bidirectional: true) == 0)
        }
    }

    @Test("Rounding at a fractional boundary cannot immediately reverse a shift", arguments: [CGFloat(100.1), 100.4])
    func fractionalLoopBoundary(step: CGFloat) throws {
        let loop = try #require(LoopWindow(count: 5, lanes: 1, stride: step, viewport: 641))
        let start = CGFloat(loop.margin) * step
        let end = CGFloat(loop.period + loop.margin) * step
        func shift(_ offset: CGFloat) -> CGFloat {
            loop.shift(at: offset, stride: step, bidirectional: true)
        }
        #expect(shift(start) == 0)
        #expect(shift(end) == -CGFloat(loop.period) * step)
        #expect(shift(start - 0.25) == CGFloat(loop.period) * step)
        for offset in [end, start.nextDown, start - 0.25] {
            #expect(shift(offset + shift(offset)) == 0)
        }
    }

    @Test("Unsafe or empty window dimensions fall back to a single pass")
    func windowLimits() {
        func window(_ count: Int = 2, lanes: Int = 1, stride: CGFloat = 1, viewport: CGFloat = 1) -> LoopWindow? {
            LoopWindow(count: count, lanes: lanes, stride: stride, viewport: viewport)
        }
        #expect(window(0) == nil)
        #expect(window(lanes: 0) == nil)
        #expect(window(lanes: 65) == nil)
        #expect(window(stride: 0.5) == nil)
        #expect(window(stride: .infinity) == nil)
        #expect(window(viewport: 0) == nil)
        #expect(window(viewport: .infinity) == nil)
        #expect(window(viewport: 1024.1) == nil)
        #expect(window(Int.max / 128 + 1) == nil)
        let largest = Int.max / 128
        #expect(window(largest, viewport: 1024)?.capacity == largest + 4 * 1026)
        #expect(window(largest, lanes: 64, viewport: 1024) == nil)
    }

    @Test("The loop budget counts replicas, including viewport padding, and keeps complete periods")
    func replicaBudget() throws {
        func window(_ count: Int, _ columns: Int) -> LoopWindow? {
            LoopWindow(count: count, lanes: columns, stride: 100, viewport: 100)
        }
        let exact = try #require(window(8174, 3))
        #expect(exact.capacity - exact.count == 16_384)
        #expect(window(8176, 3) == nil)
        #expect(window(10_001, 4) == nil)
        #expect(window(10_001, 6) == nil)
        #expect(window(10_001, 64) == nil)
        #expect(window(10_001, 2) != nil)
        #expect(window(100_000, 4)?.capacity == 100_048)
        #expect(window(100_000, 1)?.capacity == 100_012)
        #expect(window(Int.max / 128, 64) == nil)
    }
}
