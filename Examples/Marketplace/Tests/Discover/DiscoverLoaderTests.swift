// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

import Testing

@testable import Marketplace

extension ShopScreenTests {
    @Test("Leaving Discover cancels every pending shelf and a replay starts fresh requests")
    func cancelDiscoverLoads() {
        let loader = DiscoverLoader()
        loader.reload()
        let first = loader.shelves.compactMap(\.activeRequest)
        #expect(first.count == 3)

        loader.cancelLoads()
        #expect(loader.shelves.allSatisfy { $0.phase == .idle && $0.activeRequest == nil })

        loader.reload()
        defer { loader.cancelLoads() }
        let replay = loader.shelves.compactMap(\.activeRequest)
        #expect(replay.map(\.sectionID) == first.map(\.sectionID))
        #expect(replay.allSatisfy { !first.contains($0) })
    }
}
