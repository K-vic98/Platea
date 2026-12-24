// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

import PlateaPaging
import Testing

extension SectionStateTests {
    @Test("A stale completion cannot finish a sibling that started from the same idle value")
    func independentCopies() throws {
        var first = Block(sectionID: "featured")
        var second = first
        let a = first.reduce(.appeared)
        let b = second.reduce(.appeared)
        let old = try #require(a)
        let current = try #require(b)
        #expect(old.serial == current.serial)
        #expect(old != current)
        #expect(first != second)
        _ = second.reduce(.failed(old, "offline"))
        _ = second.reduce(.loaded(old, [41]))
        #expect(second.activeRequest == current)
        var observing = second
        #expect(observing == second)
        _ = observing.reduce(.loaded(current, [42]))
        #expect(observing.value == [42])
        #expect(second.value == nil)
    }

    @Test func cancelResetAndRejectStaleOrForeignResults() throws {
        var a = Block(sectionID: "a")
        var b = Block(sectionID: "b")
        let first = a.reduce(.appeared)
        let other = b.reduce(.appeared)
        let old = try #require(first)
        let foreign = try #require(other)
        _ = a.reduce(.loaded(foreign, [7]))
        #expect(a.activeRequest == old)
        let duplicate = a.reduce(.appeared)
        #expect(duplicate == nil)
        let refresh = a.reduce(.refresh)
        #expect(refresh == nil)
        #expect(a.activeRequest == old)
        _ = a.reduce(.cancel)
        #expect(a.phase == .idle)
        let second = a.reduce(.appeared)
        let cancelled = try #require(second)
        _ = a.reduce(.reset)
        let cleared = a
        _ = a.reduce(.loaded(cancelled, [2]))
        _ = a.reduce(.failed(cancelled, "late"))
        #expect(a == cleared)
        let new = a.reduce(.appeared)
        let accepted = try #require(new)
        #expect(accepted.serial == cancelled.serial + 1)
        _ = a.reduce(.loaded(cancelled, [2]))
        _ = a.reduce(.failed(old, "late"))
        #expect(a.activeRequest == accepted)
        #expect(a.value == nil)
        _ = a.reduce(.loaded(accepted, []))
        #expect(a.value == [] && a.phase == .ready)
        _ = a.reduce(.reset)
        #expect(a.value == nil && a.phase == .idle)
    }
}
