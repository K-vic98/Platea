// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

import PlateaPaging
import Testing

extension PageStateTests {
    @Test("A response from a previous screen cannot finish a recreated list with the same ID")
    func recreatedList() throws {
        var list = List(listID: "shop")
        let old = try list.requireRequest(for: .appeared)
        list = List(listID: "shop")
        let current = try list.requireRequest(for: .appeared)
        #expect(old.serial == current.serial)
        #expect(old != current)
        _ = list.reduce(.loaded(old, items: [Row(id: 1)], next: nil))
        _ = list.reduce(.failed(old, "late"))
        #expect(list.activeRequest == current)
        #expect(list.items.isEmpty)
        _ = list.reduce(.loaded(current, items: [Row(id: 2)], next: nil))
        #expect(list.items == [Row(id: 2)])
    }

    @Test func separateCategoriesCancelAndResetRejectLateResponses() throws {
        var serials = List(listID: "serials")
        var films = List(listID: "films")
        let a = try serials.requireRequest(for: .appeared)
        let b = try films.requireRequest(for: .appeared)
        #expect(films.reduce(.loaded(a, items: [Row(id: 1)], next: nil)) == nil)
        #expect(films.phase == .loading(b))
        #expect(films.reduce(.cancel) == nil)
        #expect(films.reduce(.failed(b, "late")) == nil)
        #expect(films.phase == .idle)
        #expect(serials.reduce(.reset) == nil)
        let current = try serials.requireRequest(for: .appeared)
        #expect(serials.reduce(.failed(a, "stale")) == nil)
        #expect(serials.phase == .loading(current))
    }
}
