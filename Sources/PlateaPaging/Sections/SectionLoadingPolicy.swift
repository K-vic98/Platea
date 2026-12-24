// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

/// Choose how many requests run together and when the caller receives their results.
///
/// Pass an app-owned async function as `fetch`. Return a Result or an application event
/// for each request so one failure can be displayed independently of its siblings.
public struct SectionLoadingPolicy: Sendable, Equatable {
    /// Determines admission to a structured task group.
    public enum Execution: Sendable, Equatable {
        /// Complete one request before starting the next, in input order.
        case sequential
        /// Allow at most this many requests in flight. Values below one act as one.
        case parallel(maxConcurrent: Int)
    }

    /// Determines when to commit completed work.
    public enum Presentation: Sendable, Equatable {
        /// Send a single-element batch in completion order. Await the update before admitting a replacement.
        case asReady
        /// Unless cancelled, send one batch in input order after all requests finish, including failures.
        /// Cancellation can discard the batch even if some or all fetches have run.
        case together
    }

    /// The concurrency limit for this batch.
    public var execution: Execution
    /// The commit behavior for this batch.
    public var presentation: Presentation

    /// Defaults to up to four concurrent requests and incremental presentation.
    public init(execution: Execution = .parallel(maxConcurrent: 4), presentation: Presentation = .asReady) {
        self.execution = execution
        self.presentation = presentation
    }

    /// Run one batch. Updates run serially and inherit the caller's isolation by default.
    /// A nonisolated caller gets no main actor guarantee. Call from `@MainActor` to update UI.
    ///
    /// An empty input produces no updates. Cancellation stops admission and signals existing
    /// children. This method waits for them, even if `fetch` ignores cancellation.
    /// Results still awaiting delivery are discarded when cancellation is observed.
    /// An update already in progress can finish. Invalidate outstanding section tokens
    /// when cancelling a screen.
    public func load<Request: Sendable, Output: Sendable>(
        _ requests: [Request],
        isolation: isolated (any Actor)? = #isolation,
        fetch: @escaping @Sendable (Request) async -> Output,
        onUpdate: ([(request: Request, result: Output)]) async -> Void
    ) async {
        guard !requests.isEmpty else { return }
        let limit: Int
        switch execution {
        case .sequential: limit = 1
        case .parallel(let count): limit = max(1, count)
        }
        await withTaskGroup(of: (Int, Output).self, isolation: isolation) { group in
            var inputs = requests.enumerated().makeIterator()
            var available = limit
            while available > 0, let (index, request) = inputs.next(),
                group.addTaskUnlessCancelled(operation: { (index, await fetch(request)) })
            {
                available -= 1
            }
            let capacity =
                switch (presentation, group.isEmpty) {
                case (.together, false): requests.count
                case (.asReady, _), (.together, true): 0
                }
            var ordered = [Output?](repeating: nil, count: capacity)
            while let (index, output) = await group.next() {
                guard !Task.isCancelled else { return }
                switch presentation {
                case .asReady: await onUpdate([(requests[index], output)])
                case .together: ordered[index] = .some(output)
                }
                if let (next, request) = inputs.next() {
                    _ = group.addTaskUnlessCancelled { (next, await fetch(request)) }
                }
            }
            if presentation == .together {
                let batch = ordered.enumerated().compactMap { index, output in
                    output.map { (request: requests[index], result: $0) }
                }
                guard !Task.isCancelled else { return }
                await onUpdate(batch)
            }
        }
    }
}
