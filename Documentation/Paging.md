# Load pages and independent sections

Use `PageState` for a list with a continuation cursor. Use `SectionState` for a block that loads and retries independently. Your app starts and cancels requests. Both types live in `PlateaPaging` and work without UIKit.

## Load a page

Keep one `PageState` for the lifetime of a list. Send `.appeared` when the screen opens. If `reduce` returns a request, fetch that page and send the same request back with the result.

This example runs in a Swift script or `main.swift`. In Swift 6.0 or 6.1, omit the two type-level `nonisolated` modifiers. They keep the model independent of the UI in apps with MainActor default isolation.

```swift
import PlateaPaging

nonisolated struct Lot: Identifiable, Equatable, Sendable {
    let id: Int
    let name: String
}

nonisolated enum LoadError: Equatable, Sendable { case offline }
var page = PageState<Lot, Int, LoadError>(listID: "shop")
if let request = page.reduce(.appeared) {
    let items = [Lot(id: 1, name: "Ethiopia Guji")]
    let followUp = page.reduce(.loaded(request, items: items, next: nil))
    assert(followUp == nil && page.items == items)
}
```

This page has one item and ends with `next: nil`. In your app, use the items and cursor from your client and pass back the original `request`.

- **Empty or overlapping page** - execute any follow-up request returned by `reduce`. A fresh cursor can lead to more items.
- **New search** - cancel the old task, send `.reset`, then send `.appeared`. The original request identifies the attempt even when two screens share a list ID and serial number.
- **Refresh** - send `.refresh` to keep visible content until the new page arrives.
- **Failure** - send `.failed(request, error)`. When the user tries again, send `.retry`.

## Connect a collection to your page state

Use `grid.prefetch(Product.self)` to warm an app-owned cache. Its asynchronous handler receives a context with the section ID, slot ID, remaining item count and estimated cell size, plus the product. UIKit may skip the hint or report a zero size. Support normal cell configuration in both cases. Honor task cancellation when a model moves, changes or leaves the screen. Call `grid.prefetch(Product.self, perform: nil)` to cancel that type’s tasks and remove its loader. Paging remains independent.

Use `grid.onNearEnd(of: "coffee", trigger: .display)` to wait for the last card. The default trigger, `.prefetchAndDisplay`, also accepts prefetch hints, even without an image loader. The threshold counts the items after the placement and defaults to zero. Use `willDisplayItem` for synchronous per-card work.

**Paging signals can repeat.** Platea coalesces hints for each finite section and delivers them after the UIKit callback. Guard the cursor and in-flight request in the client. See [the external store example](ExistingStore.md) for both timings.

```swift
import Platea

@MainActor
func observeCatalog(_ grid: any PlateaGrid, requestPage: @escaping @MainActor () -> Void) {
    grid.onNearEnd(of: "coffee", within: 3) { _ in requestPage() }
}
```

Send `.nearEnd` from that callback. Keep the page request independent of any single cell. Use `PageState` to ignore duplicate loads across turns. Call `cancelPrefetching()` on a query reset and pass `perform: nil` to remove a boundary. A manual continuation button can cover short lists and skipped hints.

## Load independent sections

A client chooses two policies. The first determines when work starts. The second determines when the caller can render the results. The [Discover example](../Examples/Marketplace/App/Discover/DiscoverController+Menu.swift) lets you change either in **Shop → More → Demo → Discover collections**.

| Requests | Display | What happens |
| --- | --- | --- |
| Parallel | As ready | Start several requests. Render each result as it arrives, keeping the declared section order. |
| Parallel | All at once | Run several requests and render one ordered batch unless cancelled. |
| One at a time | As ready | Fetch and commit each block before starting the next request. |
| One at a time | All at once | Fetch in order and commit the whole set once unless cancelled. |

```swift
import PlateaPaging

@MainActor
func loadShelves(
    ids: [String],
    fetch: @escaping @Sendable (String) async -> Result<[String], ShelfError>,
    commit: ([(request: String, result: Result<[String], ShelfError>)]) -> Void
) async {
    let policy = SectionLoadingPolicy(execution: .parallel(maxConcurrent: 3), presentation: .asReady)
    await policy.load(ids, fetch: fetch, onUpdate: { batch in commit(batch) })
}

enum ShelfError: Error { case offline }
```

Choose `.sequential` or `.parallel(maxConcurrent:)` and `.asReady` or `.together`. The library uses a structured task group with a limit per batch. The default is four concurrent requests with progressive updates. The app supplies the async work. Return a result per section so a single failure can be retried. A client with a fixed set of unrelated operations can also use `async let` directly.

Keep one `SectionState<Value, Failure>` per section. Reduce every result in the callback before building a single snapshot. Map sections in screen order. A refresh retains the last value after failure. Send `.retry` only to the failed state. Cancel the batch task and reset affected states when a query changes. The [full example](../Sources/PlateaPaging/PlateaPaging.docc/LoadingSections.md) checks tokens, cancellation and ordering.

`onUpdate` runs in the caller’s isolation. Call from `@MainActor` to update a screen. Cancelling a batch discards undelivered results. The task group waits for its children, so each fetch should respond to cancellation.
