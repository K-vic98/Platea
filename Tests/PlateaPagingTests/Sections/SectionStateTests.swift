// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

import PlateaPaging
import Testing

struct SectionStateTests {
    typealias Block = SectionState<[Int], String>

    @Test func retryOnlyTheFailedBlockAndKeepDisplayOrder() throws {
        var blocks = ["one", "two", "three"].map(Block.init(sectionID:))
        let requests = try blocks.indices.map { index in
            let request = blocks[index].reduce(.appeared)
            return try #require(request)
        }
        _ = blocks[2].reduce(.loaded(requests[2], [3]))
        _ = blocks[1].reduce(.failed(requests[1], "offline"))
        _ = blocks[0].reduce(.loaded(requests[0], [1]))
        let neighbors = [blocks[0], blocks[2]]
        let next = blocks[1].reduce(.retry)
        let retry = try #require(next)
        #expect(retry.sectionID == "two")
        #expect(retry.serial > requests[1].serial)
        let duplicate = blocks[1].reduce(.retry)
        #expect(duplicate == nil)
        _ = blocks[1].reduce(.failed(requests[1], "late"))
        #expect(blocks[1].activeRequest == retry)
        _ = blocks[1].reduce(.loaded(retry, [2]))
        #expect(blocks.compactMap(\.value) == [[1], [2], [3]])
        #expect([blocks[0], blocks[2]] == neighbors)
    }

    @Test("Refresh can start without content and a failed first load waits for an explicit request")
    func refreshWithoutContent() throws {
        var state = Block(sectionID: "history")
        let first = state.reduce(.refresh)
        let initial = try #require(first)
        _ = state.reduce(.failed(initial, "offline"))
        let failed = state
        let appearance = state.reduce(.appeared)
        #expect(appearance == nil)
        _ = state.reduce(.cancel)
        #expect(state == failed)
        #expect(state.phase == .failed("offline") && state.value == nil)

        let next = state.reduce(.refresh)
        let replacement = try #require(next)
        #expect(replacement.serial == initial.serial + 1)
        _ = state.reduce(.cancel)
        #expect(state.phase == .idle && state.value == nil)
    }

    @Test("A successful nil survives a cancelled refresh, failure and retry until reset")
    func successfulNil() throws {
        var state = SectionState<Int?, String>(sectionID: "score")
        #expect(state.value == nil)
        let first = state.reduce(.appeared)
        let initial = try #require(first)
        _ = state.reduce(.loaded(initial, nil))
        #expect(state.phase == .ready)
        #expect(state.value == .some(nil))

        let pending = state.reduce(.refresh)
        let cancelled = try #require(pending)
        _ = state.reduce(.cancel)
        _ = state.reduce(.loaded(cancelled, 41))
        #expect(state.phase == .ready)
        #expect(state.value == .some(nil))
        let next = state.reduce(.refresh)
        let refresh = try #require(next)
        _ = state.reduce(.failed(refresh, "offline"))
        #expect(state.phase == .failed("offline"))
        #expect(state.value == .some(nil))
        let retry = state.reduce(.retry)
        let active = try #require(retry)
        #expect(state.value == .some(nil))
        _ = state.reduce(.reset)
        _ = state.reduce(.loaded(active, 42))
        #expect(state.phase == .idle && state.value == nil)
    }

    @Test func refreshKeepsValueAcrossFailureAndRetry() throws {
        var state = Block(sectionID: "history")
        let first = state.reduce(.appeared)
        let initial = try #require(first)
        _ = state.reduce(.loaded(initial, [41]))
        let refresh = state.reduce(.refresh)
        let active = try #require(refresh)
        let duplicate = state.reduce(.refresh)
        #expect(duplicate == nil)
        #expect(state.value == [41])
        _ = state.reduce(.failed(active, "offline"))
        _ = state.reduce(.cancel)
        #expect(state.phase == .failed("offline"))
        #expect(state.value == [41])
        _ = state.reduce(.retry)
        _ = state.reduce(.cancel)
        #expect(state.phase == .ready)
        #expect(state.value == [41])
        let next = state.reduce(.refresh)
        let last = try #require(next)
        _ = state.reduce(.loaded(last, [42]))
        #expect(state.value == [42])
    }
}
