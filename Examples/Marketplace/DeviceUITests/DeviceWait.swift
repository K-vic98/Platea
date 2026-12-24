// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

import Testing

@MainActor
func waitFor(_ message: Comment, until condition: () -> Bool) async throws {
    let deadline = ContinuousClock.now + .seconds(8)
    while !condition() {
        try #require(ContinuousClock.now < deadline, message)
        try await Task.sleep(for: .milliseconds(100))
    }
}
