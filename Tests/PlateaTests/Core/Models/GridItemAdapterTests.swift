// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

import Foundation
import Testing

@testable import Platea

extension PlateaTests {
    @Test("String IDs and existing values can become placements without duplicating their fields")
    func adaptingValues() throws {
        struct Movie: Identifiable, GridItemModel {
            let id: String
        }
        let film = Movie(id: "mist")
        #expect(film.slotID == "mist")
        let first = GridItemAdapter(film, slotID: "one")
        let copy = GridItemAdapter(film, slotID: "two")
        #expect(first != copy)
        #expect(first != GridItemAdapter(Movie(id: "rift"), slotID: "one"))
        #expect(first == GridItemAdapter(film, slotID: "one", content: film))
        let section = GridSection(id: "movies", layout: .list, items: [first, copy])
        #expect(try GridSnapshot([section]).itemCount == 2)

        struct Record: Sendable {
            let action: Int
        }
        let card = GridItemAdapter(Record(action: 1), slotID: "a", content: "Title")
        let updated = GridItemAdapter(Record(action: 2), slotID: "a", content: "Title")
        #expect(card.value.action == 1)
        #expect(card == updated)
        func plan(_ item: GridItemAdapter<Record, String>) throws -> GridSnapshot {
            try GridSnapshot([.init(id: "row", layout: .list, items: [item])])
        }
        let previous = try plan(card)
        #expect(try plan(updated).update(from: previous) == nil)
        let renamed = GridItemAdapter(updated.value, slotID: "a", content: "New")
        let change = try plan(renamed).update(from: previous)
        #expect(change?.changedItems.map(\.slot) == ["a"])
        #expect(change?.invalidatesLayout == false)
    }
}
