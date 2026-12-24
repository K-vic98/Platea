// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

import Foundation
import Testing

@testable import Platea

extension PlateaTests {
    @Test func sameProjectAcrossSectionsAndRepeats() throws {
        let sections = [
            GridSection(id: "set:7", layout: rail, items: [Poster("42:0"), Poster("42:1")]),
            GridSection(id: "catalog", layout: catalog, items: [Poster("42:0")]),
        ]
        let plan = try GridSnapshot(sections)
        #expect(Set(plan.slots.flatMap { $0 }).count == 3)
        let moved = try GridSnapshot(sections.reversed())
        #expect(moved.sections.map(\.id) == ["catalog", "set:7"])
        #expect(Set(moved.slots.flatMap { $0 }) == Set(plan.slots.flatMap { $0 }))
        #expect(moved.update(from: plan)?.changedItems.isEmpty == true)
    }

    @Test func changingRendererReplacesCellIdentity() throws {
        let old = try GridSnapshot([.init(id: "hero", layout: rail, items: [Poster("1")])])
        let new = try GridSnapshot([.init(id: "hero", layout: rail, items: [Banner(slotID: "1")])])
        #expect(old.slots.flatMap { $0 } != new.slots.flatMap { $0 })
        #expect(new.update(from: old)?.changedItems.isEmpty == true)
    }

    @Test("Only a final nonempty section can repeat vertically")
    func finalLoop() throws {
        let layout = GridLayout.loopingGrid(columns: 2, height: 134)
        #expect(layout.itemWidth(in: 400, regular: true) == 180)
        let tail = GridSection(id: "tail", layout: layout, items: [Poster("one"), Poster("two")])
        #expect(throws: GridError.invalidLayout("tail")) {
            try GridSnapshot([tail, GridSection(id: "next", layout: .list, items: [Poster("a")])])
        }
        let snapshot = try GridSnapshot([tail, GridSection(id: "empty", layout: .list, items: [])])
        #expect(snapshot.itemCount == 2)
        let first = try #require(snapshot.slots.first?.first)
        var replica = first
        replica.replica = 12
        #expect(first != replica)
        #expect(Set([first, replica, replica.original]).count == 2)
        #expect(snapshot.values[replica] == nil)
        #expect(replica.original == first)
        #expect(snapshot.values[replica.original]?.slotID == "one")
    }
}
