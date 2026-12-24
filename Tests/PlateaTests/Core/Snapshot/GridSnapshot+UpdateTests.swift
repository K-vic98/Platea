// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

import Foundation
import Testing

@testable import Platea

extension PlateaTests {
    @Test("Replacing an emptied section with the same slots only reconfigures retained cards")
    func sectionReplacement() throws {
        func row(_ id: String, _ items: [Poster]) -> GridSection {
            GridSection(id: id, layout: rail, items: items)
        }
        let before = try GridSnapshot([row("old", [Poster("a")]), row("kept", [Poster("a")])])
        let single = try GridSnapshot([row("old", [Poster("a")])])
        #expect(before != single)
        #expect(single != before)
        let after = try GridSnapshot([
            row("old", []), row("new", [Poster("a", 1)]), row("kept", [Poster("a", 2)]),
        ])
        #expect(before != after)
        #expect(after.position(in: "old", slot: nil) == nil)
        #expect(after.position(in: "new", slot: nil)?.section == 0)
        let update = try #require(after.update(from: before))
        #expect(update.changedItems.map(\.section) == ["kept"])
        #expect(!update.invalidatesLayout)
    }

    @Test("Skip a repeated snapshot, retain layout-only edits, moves, reconfigurations and removal")
    func updateKinds() throws {
        func screen(_ layout: GridLayout, _ items: [Poster]) throws -> GridSnapshot {
            try GridSnapshot([.init(id: "shelf", layout: layout, items: items)])
        }
        let items = [Poster("a"), Poster("b")]
        let old = try screen(catalog, items)
        let unchanged = try screen(catalog, items)
        #expect(unchanged.update(from: old) == nil)
        let list = try screen(.list, items)
        #expect(list.update(from: old)?.invalidatesLayout == true)
        let moved = try screen(catalog, items.reversed())
        #expect(moved.update(from: old)?.changedItems.isEmpty == true)
        let edited = try screen(catalog, [Poster("a", 42, "Updated"), items[1]])
        #expect(edited.update(from: old)?.changedItems.map(\.slot) == ["a"])
        #expect(GridSnapshot().update(from: old) != nil)
    }

    @Test("Retained edits follow the new order across sections, renderer swaps and empty sections")
    func orderedEdits() throws {
        let empty = GridSection(id: "empty", layout: .list, items: [])
        let a = GridSection(id: "a", layout: .list, items: [Poster("one"), Poster("two")])
        let b = GridSection(id: "b", layout: .list, items: [Poster("one"), Banner(slotID: "two")])
        let old = try GridSnapshot([a, empty, b])
        try #require(old.slots.map(\.count) == [2, 2])
        let first = GridSection(id: "a", layout: .list, items: [Poster("one", 7), Poster("two", 8)])
        let second = GridSection(id: "b", layout: .list, items: [Poster("one", 9), Banner(slotID: "two")])
        let edited = try GridSnapshot([empty, first, second])
        let changes = try #require(edited.update(from: old)?.changedItems)
        #expect(changes == [old.slots[0][0], old.slots[0][1], old.slots[1][0]])
        let swapped = GridSection(id: "b", layout: .list, items: [Poster("two"), Poster("one", 9)])
        let moved = try GridSnapshot([swapped, first, empty])
        let movedChanges = try #require(moved.update(from: old)?.changedItems)
        #expect(movedChanges == [old.slots[1][0], old.slots[0][0], old.slots[0][1]])
    }

    @Test func reconfigureOnlyChangedRetainedItem() throws {
        func plan(_ items: [Poster]) throws -> GridSnapshot {
            try GridSnapshot([.init(id: "set", layout: rail, items: items)])
        }
        let old = try plan([Poster("1"), Poster("2", 12), Poster("3", 3)])
        let new = try plan([Poster("2", 12), Poster("1", 42, "New"), Poster("4", 4)])
        let delta = try #require(new.update(from: old)?.changedItems)
        #expect(delta.map { $0.slot } == ["1"])
        #expect(new.slots.joined().map { $0.slot } == ["2", "1", "4"])
    }

    @Test func spacingChangesLayoutWithoutChangingIdentity() throws {
        func make(_ spacing: GridSpacing) throws -> GridSnapshot {
            try GridSnapshot([.init(id: "a", layout: catalog, items: [Poster("a")], spacing: spacing)])
        }
        let base = try make(.standard)
        let compact = try make(.zero)
        #expect(base != compact)
        #expect(compact != base)
        #expect(base.itemCount == 1)
        let resized = try GridSnapshot([.init(id: "a", layout: rail, items: [Poster("a")])])
        #expect(resized.changedLayout(for: "a", from: base))
        #expect(compact.changedLayout(for: "a", from: base))
        #expect(!base.changedLayout(for: "a", from: base))
        #expect(!base.changedLayout(for: "a", from: GridSnapshot()))
        #expect(compact.update(from: base)?.changedItems.isEmpty == true)
        try base.validate(registered: [ObjectIdentifier(Poster.self)])
        #expect(throws: GridError.invalidLayout("a")) { try make(.init(itemGap: -1)) }
        #expect(throws: GridError.invalidLayout("a")) { try make(.init(rowGap: .infinity)) }
    }
}
