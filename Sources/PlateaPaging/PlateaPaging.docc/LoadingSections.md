# Load a screen in independent sections

Separate the order of work from the moment results become visible.

## Pick two policies

Use ``SectionLoadingPolicy`` once per screen or per batch. A structured task group calls `fetch` for each admitted input. The client supplies an `onUpdate` closure that receives an array in both modes. Each `.asReady` update contains exactly one result.

Updates run serially and inherit the caller's actor by default. Call `load` from an `@MainActor` method to update UI directly. A nonisolated caller has no guarantee that updates run on the main actor.

| Execution | Presentation | Behavior |
| --- | --- | --- |
| Parallel | As ready | Start up to the configured limit. Update each finished section immediately. |
| Parallel | Together | Run with the same limit. Submit one ordered batch after the last result. |
| Sequential | As ready | Start the next request after committing the previous one. |
| Sequential | Together | Run one request at a time. Commit once at the end. |

The default is up to four concurrent requests and incremental presentation. A parallel limit of one or less behaves like sequential execution. With `.asReady`, each update finishes before a replacement request starts. Other requests already in flight can continue. Keep the update short.

Use a smaller limit for an endpoint with a tighter budget. Use a separate batch for a second phase that depends on a previous result. A fixed set of unrelated requests can also use Swift's `async let` directly in the app.

## Keep the order stable when requests finish out of order

Keep one ``SectionState`` per block and a fixed display order. Reduce the whole callback batch before building the snapshot. This makes the presentation policy observable even when responses arrive close together.

```swift
import PlateaPaging

@MainActor
final class Shelves {
    enum Failure: Error, Equatable { case offline }
    typealias Block = SectionState<[String], Failure>
    var blocks = ["recent", "suggested", "saved"].map(Block.init(sectionID:))
    var policy = SectionLoadingPolicy(execution: .parallel(maxConcurrent: 2), presentation: .asReady)

    func run(
        _ event: Block.Event,
        sectionID: String? = nil,
        fetch: @escaping @Sendable (String) async -> Result<[String], Failure>,
        render: ([Block]) -> Void
    ) async {
        let requests = blocks.indices.compactMap { index -> Block.Request? in
            guard sectionID == nil || sectionID == blocks[index].sectionID else { return nil }
            return blocks[index].reduce(event)
        }
        guard !requests.isEmpty else { return }
        render(blocks)
        await policy.load(requests) { request in
            await fetch(request.sectionID)
        } onUpdate: { batch in
            for (request, result) in batch {
                guard let index = blocks.firstIndex(where: { $0.sectionID == request.sectionID }) else { continue }
                switch result {
                case .success(let items): _ = blocks[index].reduce(.loaded(request, items))
                case .failure(let failure): _ = blocks[index].reduce(.failed(request, failure))
                }
            }
            render(blocks)
        }
        if Task.isCancelled {
            for request in requests {
                if let index = blocks.firstIndex(where: { $0.activeRequest == request }) {
                    _ = blocks[index].reduce(.cancel)
                }
            }
        }
    }
}
```

The first render above is an optional presentation of pending work. In together mode the result callback runs at most once. Submit the full current screen on each render. A failed result occupies its own slot so other sections remain available.

## Choose the next section event

| Event | When it starts a request |
| --- | --- |
| `.appeared` | Only while idle. Returning to a failed section leaves its error visible. |
| `.refresh` | Whenever no request is active. Without a previous value this starts the first load. |
| `.retry` | Only after a failure. Pass the failed section's ID to retry that block alone. |

Use `phase` to decide whether to show progress or an error. Use `value` to decide whether to retain content during either state. Both initial loads and refreshes use the same request type. If the last response was an empty collection, it still counts as a success. For `SectionState<Int?, Failure>`, a successful nil leaves `value` equal to `.some(nil)`. The outer optional stays empty until the first success and becomes empty again on reset.

## Own the lifetime

On a query change, cancel the parent task, send `.reset` to clear the value and invalidate old tokens, then start a new load. Return the exact request with each result. Independent sections can issue the same diagnostic serial number.

On a temporary disappearance, cancel the task and send `.cancel` to the affected sections. An active section returns to `.ready` if it has a committed value and to `.idle` otherwise. Without an active request, `.cancel` leaves the state unchanged, including any error. Neither state event cancels the client task.

Cancellation signals the child tasks and stops new requests from joining the group. The group waits for every admitted child to finish. If the transport ignores cancellation, `load` can stay suspended until the request completes or times out.

In `.together` mode, some or all requests may have run when cancellation is observed before delivery. The entire batch is discarded. In `.asReady` mode, prior updates remain committed. In either mode, an `onUpdate` already in progress can finish. Check cancellation and request tokens again after suspending inside the callback.

Use ``PageState`` for a paginated section. A stand-alone section may hold any equatable, sendable payload, including a typed enum with different kinds of data. No UIKit controller, reducer framework or network client is required.

## Retry one page independently

When only the catalog needs a retry, reduce its failure with the outstanding request token. The executable example checks that the retry keeps its cursor and merges a repeated product by ID.

@Snippet(path: "main", slice: "retry")
