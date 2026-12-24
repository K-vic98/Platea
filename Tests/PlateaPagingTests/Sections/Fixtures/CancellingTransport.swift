// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

import Testing

// The parent admits its initial requests on this actor before the first fetch can cancel it.
@MainActor
final class CancellingTransport {
    var parent: Task<Void, Never>?
    private(set) var completed: [Int] = []

    func fetch(_ id: Int) async -> Int {
        parent?.cancel()
        await Task.yield()
        #expect(Task.isCancelled)
        completed.append(id)
        return id * 10
    }
}
