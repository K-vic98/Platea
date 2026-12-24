// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

#if canImport(UIKit)
    /// The test chooses when each delay finishes, including a late return after cancellation.
    @MainActor
    final class ManualDelay {
        private var pending: [AsyncStream<Void>.Continuation] = []
        private(set) var requests: [Duration] = []

        func sleep(_ duration: Duration) async throws {
            let (stream, continuation) = AsyncStream<Void>.makeStream()
            requests.append(duration)
            pending.append(continuation)
            for await _ in stream { break }
            try Task.checkCancellation()
        }

        func finish() {
            for task in pending { task.finish() }
            pending.removeAll()
        }
    }
#endif
