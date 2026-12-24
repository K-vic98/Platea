// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

import Testing

@MainActor
@Suite(.serialized)
struct ShopScreenTests {
    func waitFor(_ predicate: () -> Bool) async throws {
        for _ in 0..<120 {
            if predicate() { return }
            try await Task.sleep(for: .milliseconds(25))
        }
        try #require(predicate())
    }
}
