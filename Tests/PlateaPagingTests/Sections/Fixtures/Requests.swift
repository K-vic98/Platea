// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

import Testing

actor Requests {
    private var started: [Int] = []
    private var finished: Set<Int> = []
    private var inFlight = 0
    private(set) var maxInFlight = 0

    func fetch(_ id: Int) async -> Int {
        started.append(id)
        inFlight += 1
        maxInFlight = max(maxInFlight, inFlight)
        let deadline = ContinuousClock.now + .seconds(2)
        while !finished.contains(id), ContinuousClock.now < deadline, !Task.isCancelled {
            try? await Task.sleep(for: .milliseconds(2))
        }
        inFlight -= 1
        return id * 10
    }

    func waitForStart(_ id: Int) async throws {
        let deadline = ContinuousClock.now + .seconds(1)
        while !started.contains(id), ContinuousClock.now < deadline {
            try? await Task.sleep(for: .milliseconds(2))
        }
        try #require(started.contains(id), "Request \(id) did not start")
    }

    func finish(_ id: Int) {
        finished.insert(id)
    }
}
