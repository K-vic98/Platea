# Connect an existing store

Keep the screen's reducer, effects and navigation in the app. Register once, send actions from the grid and render the committed items whenever the store changes. This example uses a finite collection with one placement per ID.

## Choose the timing

| Screen requirement | Install one callback | When it can fire |
| --- | --- | --- |
| Keep the existing last-card behavior | `onNearEnd(of: "collections", trigger: .display)` | UIKit is about to display the last placement. Prefetch alone cannot trigger it. |
| Load ahead | `onNearEnd(of: "collections")` | Prefetch or display enters the threshold. Even `within: 0` can arrive before display. |

The default threshold is zero. Increase `within:` to include earlier cards. Both modes defer delivery until after the UIKit callback. Use `willDisplayItem` for synchronous per-card work.

**Both signals can repeat.** The grid coalesces near-end hints for a section during one main-actor turn. A later turn can deliver another hint for the same slot. A request may outlive its triggering cell. Check the current cursor and in-flight request synchronously in the reducer before starting an effect.

## Connect the callbacks

The examples use type-level `nonisolated` for apps with MainActor default isolation. With Swift 6.0 or 6.1, omit those modifiers.

The client owns `CollectionCard`. It already has a unique string ID and value equality, so it only needs a conformance. If the model has no explicit `Sendable` conformance, declare `GridItemModel` in the same file as the model so Swift can check its stored properties. The grid sends the selected card and its zero-based position together. Supply a weakly captured store if the store owns the screen.

```swift
import Platea
import PlateaPaging
import UIKit

nonisolated struct CollectionCard: Identifiable, Equatable, Sendable {
    let id: String
    let title: String
}

extension CollectionCard: GridItemModel {}

nonisolated enum PageFailure: Equatable, Sendable { case offline }
typealias CatalogPage = PageState<CollectionCard, String, PageFailure>

enum CatalogAction {
    case pressed(CollectionCard, index: Int)
    case reachedLast(slotID: String)
    case page(CatalogPage.Event)
}

@MainActor
func makeCollections(
    loadAhead: Bool = false,
    send: @escaping @MainActor (CatalogAction) -> Void
) throws -> PlateaGridView {
    let grid = PlateaGridView()
    try grid.register(CollectionCard.self, cell: UICollectionViewListCell.self) { cell, card in
        var content = cell.defaultContentConfiguration()
        content.text = card.title
        cell.contentConfiguration = content
    } onSelect: { selection in
        send(.pressed(selection.model, index: selection.itemIndex))
    }
    grid.onNearEnd(of: "collections", trigger: loadAhead ? .prefetchAndDisplay : .display) { hint in
        send(.reachedLast(slotID: hint.slotID))
    }
    return grid
}

@MainActor
func renderCollections(_ page: CatalogPage, in grid: any PlateaGrid) throws {
    let section = GridSection(
        id: "collections",
        layout: .posters(compact: 1, regular: 2, landscape: 3, aspectRatio: 1.3),
        items: page.items,
        spacing: .init(horizontalInset: 16, topInset: 16, bottomInset: 40, itemGap: 16, rowGap: 16)
    )
    try grid.render([section])
}

@MainActor
struct CatalogState {
    private(set) var page = CatalogPage(listID: "collections")

    mutating func reduce(
        _ action: CatalogAction,
        open: (CollectionCard, Int) -> Void
    ) -> CatalogPage.Request? {
        switch action {
        case .pressed(let card, let index):
            open(card, index)
            return nil
        case .reachedLast(let slot):
            guard page.items.last?.id == slot else { return nil }
            return page.reduce(.nearEnd)
        case .page(let event):
            return page.reduce(event)
        }
    }
}
```

Add the view returned by `makeCollections` to your screen and constrain its size. Keep it for calls to `renderCollections`. The same render function accepts a `PlateaController` if you prefer a separate screen.

1. Have the store send `.page(.appeared)` on entry. Execute each returned request in an app-owned effect. A nil return means there is no request to start.
2. Return `.page(.loaded(request, items: cards, next: cursor))` or `.page(.failed(request, .offline))` with the original token. Execute any follow-up returned after an empty or overlapping page. Render the committed items. The app chooses how to show loading, retry and empty states.
3. `.reachedLast` checks the slot again when the action runs. `PageState` only admits `.nearEnd` while ready with a cursor. It ignores stale responses after refresh or reset. Send `.page(.retry)` on an explicit retry. Cancel the app's tasks and pending hints when switching queries.
4. Use the event index for analytics. If navigation needs fresh store data, resolve by ID. The store may have reordered by the time the action runs.

With a larger threshold, validate that the slot is still within that distance of the end. Remove the last-slot-only check in that case. Offer a manual continuation for short lists or skipped hints. A looping grid suppresses near-end hints and reports physical copies to `willDisplayItem`. Finish paging before enabling a loop.

`PlateaPaging` is optional. An existing reducer can keep its own list, cursor and active request token. Claim the token before launching the effect, accept only its response and clear it on success, failure or cancellation. The `Platea` product has no store or networking dependency.

## Reuse a model from another module

If you cannot add a conformance, register the concrete adapter type. The example displays only a title and routes taps using a separate value. An equatable source can also use `GridItemAdapter(value, slotID: slot)` to compare the entire value.

```swift
import Platea
import UIKit

nonisolated struct Film: Sendable {
    let id: String
    let title: String
    let route: String
}

typealias FilmCard = GridItemAdapter<Film, String>

@MainActor
func showFilms(_ films: [Film], open: @escaping @MainActor (String) -> Void) throws -> PlateaController {
    let grid = PlateaController()
    try grid.register(FilmCard.self, cell: UICollectionViewListCell.self) { cell, card in
        var content = cell.defaultContentConfiguration()
        content.text = card.value.title
        cell.contentConfiguration = content
    } onSelect: { event in
        open(event.model.value.route)
    }
    let cards = films.map { FilmCard($0, slotID: $0.id, content: $0.title) }
    try grid.render([.init(id: "films", layout: .list, items: cards)])
    return grid
}
```

The adapter compares the slot and the supplied content. Include every input used by rendering, accessibility and prefetch in that content. An unchanged title here skips cell configuration. After `render` applies the new snapshot, a primary action still receives the latest route. A closure captured inside an unchanged cell would keep its old values. Use the selection callback or include those values in equality.

Give repeated placements distinct slots. Keep a dedicated display model for large payloads, mutable objects or types that cannot safely cross actors. For Swift versions before 6.2 with standard isolation, omit the type-level `nonisolated` modifiers.
