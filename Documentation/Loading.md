# Loading and pull-to-refresh

The grid owns the indicator and the lifetime of a gesture handler. The app owns the request, its outcome and the content to show. The grid works with a store, an async function or local data. No paging module is required.

| Screen state | App input | What the grid shows |
| --- | --- | --- |
| First request | Set `isLoading` to true with no visible items | Centered system activity indicator or your view |
| First request with placeholders | Render placeholder items | Only those items |
| Successful empty result or error | Set `isLoading` to false and supply your own state | No activity indicator |
| Pull on iOS | Await the refresh and keep the committed items | A refresh control above the existing cards |
| Next page | Optionally add a progress section while appending | The submitted sections, in order |

## Connect UIKit

Register a handler once. Bind the first-load flag to state changes separately. The refresh closure should return when the operation finishes, including failure or cancellation. If a store dispatches an effect, await its completion. Returning immediately after dispatch also ends the animation immediately.

```swift
import Platea
import UIKit

@MainActor
func installRefresh(on grid: any PlateaGrid, reload: @escaping @MainActor () async -> Void) {
    grid.onRefresh { await reload() }
}

@MainActor
func installBrandedControls(
    on grid: any PlateaGrid, spinner: UIView, reload: @escaping @MainActor () async -> Void
) {
    grid.loadingIndicator = spinner
    let refresh = UIRefreshControl()
    refresh.tintColor = .systemPink
    grid.onRefresh(using: refresh) { await reload() }
}

@MainActor
func showFirstPage(
    in grid: any PlateaGrid, sections: [GridSection], isInitialRequest: Bool
) throws {
    grid.isLoading = isInitialRequest
    try grid.render(sections)
}
```

Choose one installation function. Capture any object that owns the grid weakly. [Beans](../Examples/Marketplace/App/Shop/MarketController.swift) keeps its task in the screen so a search change can cancel it. A refresh never clears the snapshot on its own.

- The flag starts at `false`. An empty snapshot never triggers a request. Clear the flag when loading ends, even if the last response contained cards. Leaving it true would show the indicator again on a later empty snapshot.
- Supply an unattached self-sizing view. Platea centers it in the viewport without replacing the collection's background view. It starts and stops a `UIActivityIndicatorView` automatically. Other views can start and stop animations in `didMoveToWindow()`. Assign `nil` to restore the default spinner.
- Supply an unattached `UIRefreshControl` or reuse the current managed control. A control attached elsewhere is ignored and the previous binding stays active. Platea enables vertical bounce for short lists. An existing control attached directly to the collection keeps its own handler and lifetime.
- Before moving a custom control to another screen, remove its binding with `grid.onRefresh(perform: nil)`. If you detach it directly, the old binding leaves the new screen’s spinner alone and your code owns the original collection’s bounce setting.
- Repeated gestures are ignored while the registered handler runs. The control stops when the handler returns, even if the handler cancelled its own task. Replacing the registration or calling `grid.onRefresh(perform: nil)` cancels its task and removes the managed control. An independent store, cache or network task follows the cancellation policy of its owner.
- On a standalone `PlateaGridView`, refresh lasts until the handler finishes, you remove or replace it, or the grid is released. Removing the grid from its window alone keeps the handler installed. With `PlateaController`, releasing the controller also cancels the refresh and removes its binding, even if the grid stays alive.
- A screen with an existing full-screen loading overlay can keep `isLoading` false and use only pull-to-refresh. Choose a single presentation for each pending operation.

## Embed in SwiftUI

Apply `.loading(isInitialRequest)` to `PlateaView`. In its configuration closure, set `grid.loadingIndicator` for a custom view. On iOS, use `.refreshable { await reload() }` or install a custom control and action with `grid.onRefresh(using:perform:)` during configuration. A configured control takes precedence over an inherited refresh action. Dismantling the host cancels managed refresh work. On tvOS, use a focusable button to refresh.

## Show progress for an append

A grid can have several independent paginated sections. Insert a progress item beside the section being extended only when that request is active. Remove it on completion, cancellation or failure. Keep the pagination signal attached to the content section. For a looping catalog, finish paging before enabling the loop on the final nonempty section.

```swift
import Platea
import UIKit

struct PageProgress: GridItemModel {
    let slotID = "progress"
}

@MainActor
func registerProgress(in grid: any PlateaGrid) throws {
    try grid.register(PageProgress.self, cell: UICollectionViewListCell.self) { cell, _ in
        let spinner = UIActivityIndicatorView(style: .medium)
        spinner.startAnimating()
        let accessory = UICellAccessory.CustomViewConfiguration(customView: spinner, placement: .leading())
        cell.accessories = [.customView(configuration: accessory)]
        cell.isUserInteractionEnabled = false
    }
}

@MainActor
func renderPage(in grid: any PlateaGrid, catalog: GridSection, isAppending: Bool) throws {
    var sections = [catalog]
    if isAppending {
        sections.append(GridSection(id: "catalog-progress", layout: .list, items: [PageProgress()]))
    }
    try grid.render(sections)
}
```

The app decides whether a pull supersedes an append, how to reject stale responses and what retry does. See [Connect an existing store](ExistingStore.md) for display-only and prefetch timing. The optional `PlateaPaging` module supplies request identity and page transitions.
