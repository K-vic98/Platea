// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

import Foundation
import Testing

@testable import Platea

extension PlateaTests {
    @Test func equalityAndLookupUseTheDisplayedPlacements() throws {
        let a = GridSection(id: "top", layout: rail, items: [Poster("a")])
        let b = GridSection(id: "list", layout: .list, items: [Poster("a"), Poster("b")])
        let empty = GridSection(id: "empty", layout: .list, items: [])
        let screen = try GridSnapshot([empty, a, b])
        try #require(screen.slots.map(\.count) == [1, 2])
        let withoutEmpty = try GridSnapshot([a, b])
        let reordered = try GridSnapshot([b, a])
        let list = try GridSnapshot([.init(id: "top", layout: .list, items: a.items), b])
        let edited = try GridSnapshot([.init(id: "top", layout: rail, items: [Poster("a", 42, "Edited")]), b])
        #expect(screen == withoutEmpty)
        #expect(screen != reordered)
        #expect(screen != list)
        #expect(screen != edited)
        #expect(screen.position(in: "list", slot: nil)?.item == 0)
        #expect(screen.position(in: "list", slot: "b")?.section == 1)
        #expect(screen.position(in: "list", slot: "b")?.item == 1)
        #expect(screen.position(in: "empty", slot: nil) == nil)
        #expect(screen.position(in: "top", slot: "b") == nil)
    }

    @Test("The reservation stops at the section that fills the initial capacity")
    func reservationLimit() {
        let items = Array(repeating: Poster("a"), count: 8192)
        let row = GridSection(id: "row", layout: rail, items: items)
        var visited = 0
        let sections = [row, row, row].lazy.map { section in
            visited += 1
            return section
        }
        #expect(GridSnapshot.initialCapacity(for: sections) == 16_384)
        #expect(visited == 2)
    }

    @Test("The initial reservation never limits valid placements or changes the first error")
    func largeSnapshot() throws {
        let items = (0...8192).map { Poster(String($0)) }
        let first = GridSection(id: "first", layout: .list, items: items)
        let second = GridSection(id: "second", layout: .list, items: items)
        #expect(GridSnapshot.initialCapacity(for: [first]) == 8193)
        #expect(GridSnapshot.initialCapacity(for: [first, second]) == 16_384)
        let plan = try GridSnapshot([first, second])
        #expect(plan.itemCount == 16_386)
        let last = try #require(plan.slots.last?.last)
        #expect(plan.values[last]?.slotID == "8192")
        #expect(throws: GridError.duplicateSection("first")) { try GridSnapshot([first, first]) }
    }

    @Test func omitsEmptySections() throws {
        let empty = GridSection(id: "empty", layout: rail, items: [])
        let plan = try GridSnapshot([empty])
        #expect(plan.sections.map(\.id).isEmpty)
    }

    @Test func rejectsInvalidSections() {
        let empty = GridSection(id: "empty", layout: rail, items: [])
        let repeated = GridSection(id: "set", layout: rail, items: [Poster("1"), Poster("1")])
        let unknown = GridSection(id: "hero", layout: rail, items: [Banner(slotID: "2")])
        let invalid = GridSection(id: "x", layout: .grid(compact: 0, regular: 1, height: 20), items: [Poster("1")])

        #expect(throws: GridError.duplicateSection("empty")) {
            try GridSnapshot([empty, empty])
        }
        #expect(throws: GridError.duplicateSlot(section: "set", slot: "1")) {
            try GridSnapshot([repeated])
        }
        #expect(throws: GridError.invalidLayout("x")) {
            try GridSnapshot([invalid])
        }
        #expect(throws: GridError.unregistered(String(reflecting: Banner.self))) {
            try GridSnapshot([unknown]).validate(registered: [ObjectIdentifier(Poster.self)])
        }
    }
}
