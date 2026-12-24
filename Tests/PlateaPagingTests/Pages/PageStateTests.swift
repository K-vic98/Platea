// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

import PlateaPaging
import Testing

struct PageStateTests {
    typealias List = PageState<Row, Int, String>

    @Test("An empty page followed by a cancelled continuation resumes on entry")
    func resumeAfterFilteredPage() throws {
        var list = List(listID: "shop")
        let initial = try list.requireRequest(for: .appeared)
        let follow = try list.requireRequest(for: .loaded(initial, items: [], next: 1))
        _ = list.reduce(.cancel)
        #expect(!list.isEmpty && list.canLoadMore)
        let again = try list.requireRequest(for: .appeared)
        #expect(follow != again && again.cursor == 1)
        #expect(list.reduce(.appeared) == nil)
        _ = list.reduce(.loaded(follow, items: [Row(id: 3)], next: nil))
        #expect(list.activeRequest == again && list.items.isEmpty)
        _ = list.reduce(.loaded(again, items: [], next: nil))
        #expect(list.isEmpty && !list.canLoadMore)
        #expect(list.reduce(.appeared) == nil)
    }

    @Test("An empty refresh with a continuation can resume once after cancellation")
    func resumeAfterFilteredRefresh() throws {
        var list = List(listID: "shop")
        let initial = try list.requireRequest(for: .appeared)
        _ = list.reduce(.loaded(initial, items: [Row(id: 1)], next: 2))
        let reload = try list.requireRequest(for: .refresh)
        let follow = try list.requireRequest(for: .loaded(reload, items: [], next: 9))
        _ = list.reduce(.cancel)
        #expect(!list.isEmpty && list.canLoadMore)
        let next = try list.requireRequest(for: .appeared)
        #expect(next != follow && next.cursor == 9)
        _ = list.reduce(.loaded(next, items: [Row(id: 2)], next: nil))
        #expect(list.items.map(\.id) == [2] && !list.isEmpty)
    }

    @Test func loadOnceAppendOverlapAndStop() throws {
        var list = List(listID: "new")
        let first = try list.requireRequest(for: .appeared)
        #expect(list.reduce(.appeared) == nil)
        #expect(list.reduce(.loaded(first, items: [Row(id: 1)], next: 2)) == nil)
        try #require(list.items == [Row(id: 1)])
        let second = try list.requireRequest(for: .nearEnd)
        #expect(second.cursor == 2)
        #expect(list.reduce(.nearEnd) == nil)
        let edit = Row(id: 1, value: "seen")
        #expect(list.reduce(.loaded(second, items: [edit, Row(id: 2)], next: nil)) == nil)
        #expect(list.items == [edit, Row(id: 2)])
        #expect(list.reduce(.nearEnd) == nil)
    }

    @Test func refreshSupersedesAppendAndDoesNotBlankList() throws {
        var list = List(listID: "serials")
        let first = try list.requireRequest(for: .appeared)
        #expect(list.reduce(.loaded(first, items: [Row(id: 1)], next: 2)) == nil)
        let more = try list.requireRequest(for: .nearEnd)
        let refresh = try list.requireRequest(for: .refresh)
        #expect(list.reduce(.loaded(more, items: [Row(id: 2)], next: 3)) == nil)
        #expect(list.items == [Row(id: 1)])
        #expect(list.reduce(.failed(refresh, "offline")) == nil)
        #expect(list.phase == .failed(.refresh, "offline"))
        #expect(list.items == [Row(id: 1)])
        let retry = try list.requireRequest(for: .retry)
        #expect(list.reduce(.loaded(retry, items: [Row(id: 3)], next: nil)) == nil)
        #expect(list.items == [Row(id: 3)])
    }

    @Test func retrySameTokenAndSkipInvisiblePage() throws {
        var list = PageState<Row, String, String>(listID: "projects")
        let first = try list.requireRequest(for: .appeared)
        let more = try list.requireRequest(for: .loaded(first, items: [], next: "A"))
        #expect(list.reduce(.failed(more, "error")) == nil)
        let retry = try list.requireRequest(for: .retry)
        #expect(retry.cursor == "A")
        #expect(more != retry)
        let next = try list.requireRequest(for: .loaded(retry, items: [], next: "B"))
        #expect(list.reduce(.loaded(next, items: [], next: "A")) == nil)
        #expect(list.isEmpty)
        #expect(list.reduce(.nearEnd) == nil)
    }

    @Test("Reject duplicate first page loads and preserve the request on repeated refresh")
    func firstPageRefresh() throws {
        var list = List(listID: "coffee")
        #expect(list.activeRequest == nil)
        #expect(!list.isEmpty)
        #expect(!list.canLoadMore)
        #expect(list.reduce(.retry) == nil)
        let first = try list.requireRequest(for: .refresh)
        #expect(first.load == .initial)
        #expect(first.serial == 1)
        #expect(first.listID == list.listID)
        #expect(list.activeRequest == first)
        #expect(list.reduce(.refresh) == nil)
        #expect(list.reduce(.failed(first, "failure")) == nil)
        #expect(list.activeRequest == nil)
        let retry = try list.requireRequest(for: .refresh)
        #expect(retry.load == .initial)
        #expect(retry.serial == 2)
        #expect(list.reduce(.loaded(first, items: [Row(id: 1)], next: 3)) == nil)
        #expect(list.activeRequest == retry)
        #expect(list.reduce(.loaded(retry, items: [], next: nil)) == nil)
        #expect(list.isEmpty)
    }

    @Test("A page containing only edits advances to a fresh cursor and stops at a cycle")
    func editsOnly() throws {
        var list = List(listID: "coffee")
        let first = try list.requireRequest(for: .appeared)
        let a = Row(id: 1, value: "A")
        let b = Row(id: 1, value: "B")
        #expect(list.reduce(.loaded(first, items: [a, a], next: 0)) == nil)
        #expect(!list.isEmpty)
        #expect(list.canLoadMore)
        let more = try list.requireRequest(for: .nearEnd)
        #expect(!list.canLoadMore)
        let follow = try list.requireRequest(for: .loaded(more, items: [a, b], next: 1))
        #expect(list.items == [b])
        #expect(follow.cursor == 1)
        #expect(list.activeRequest == follow)
        #expect(list.reduce(.loaded(follow, items: [Row(id: 2)], next: 0)) == nil)
        #expect(list.items == [b, Row(id: 2)])
        #expect(!list.canLoadMore)
        #expect(list.next == nil)
    }

    @Test("Cancel an append or refresh without consuming a cursor or losing content")
    func cancelAndResume() throws {
        var list = List(listID: "coffee")
        let first = try list.requireRequest(for: .appeared)
        #expect(list.reduce(.loaded(first, items: [Row(id: 1)], next: 7)) == nil)
        let more = try list.requireRequest(for: .nearEnd)
        #expect(list.reduce(.cancel) == nil)
        #expect(list.canLoadMore)
        let retry = try list.requireRequest(for: .nearEnd)
        #expect(retry.cursor == 7)
        #expect(list.reduce(.failed(more, "cancelled")) == nil)
        #expect(list.activeRequest == retry)
        let refresh = try list.requireRequest(for: .refresh)
        #expect(refresh.load == .refresh)
        #expect(list.reduce(.refresh) == nil)
        #expect(list.reduce(.cancel) == nil)
        #expect(list.reduce(.cancel) == nil)
        #expect(list.phase == .ready)
        #expect(list.items == [Row(id: 1)])
        #expect(list.canLoadMore)
        #expect(list.reduce(.reset) == nil)
        #expect(!list.canLoadMore)
        #expect(list.items.isEmpty)
        #expect(list.next == nil)
    }
}
