# Animate a shelf update

Change the order, insert a new product and update a price in a single submission.

## Give each product a stable placement

Use the product ID as the slot when a product appears once per shelf. Keep the price in the model's equality. If the slot included a price, each price change would become a removal and an insertion.

```swift
import Platea
import UIKit

struct Offer: GridItemModel {
    let slotID: String
    let price: String
}

@MainActor
func update(_ grid: any PlateaGrid) throws(GridError) {
    let shelf = GridSection(id: "shop", layout: .list, items: [
        Offer(slotID: "nyeri", price: "$16.90"),
        Offer(slotID: "kivu", price: "$17.50"),
        Offer(slotID: "guji", price: "$14.80"),
        Offer(slotID: "huila", price: "$13.00")
    ])
    try grid.render([shelf], animated: true)
}
```

The grid skips a repeated snapshot before it creates a UIKit diff. A changed layout is applied even if every identifier stays in place. The grid skips animations when Reduce Motion is active. Register the offer type once before the first render. When slot and model type match, a changed offer reconfigures its existing cell. Configure every visible property each time, including values that return to their defaults.

## Choose a loading presentation

Set ``PlateaGrid/isLoading`` while the initial request runs. The default spinner appears only when the snapshot has no cards. Assign an unattached view to ``PlateaGrid/loadingIndicator`` to customize it. Clear the flag on success, empty results, failure and cancellation.

On iOS, register `grid.onRefresh { await reload() }` once. Use `onRefresh(using:perform:)` to supply a custom refresh control. The control ignores additional pulls until the handler returns. Replacing or removing the registration cancels its task. Releasing a ``PlateaController`` also cancels its refresh, even if the grid stays alive. The screen owns the request, the error state and any progress section during pagination.

Keep the previous snapshot during an update. Submit the replacement only when ready. An app can display placeholders on the first load by registering a separate model type with the same geometry. Disable interaction and expose a single loading announcement. Keep placeholders out of pagination and image prefetch handlers.

Beans demonstrates both policies. Use **Update shelf** for the local change, **Restore shelf** to reverse it and **More → Demo → Preview skeleton** for the first-load transition.

## Own the work behind prefetch hints

Hints may be skipped. Use the context's section ID, slot ID, remaining count and estimated size to warm a cache. Cooperate with task cancellation. Replacing a handler cancels its outstanding work. Cancel the underlying shared page request only when the owner of the list decides to do so.

For a finite section, register one `onNearEnd(of:within:trigger:perform:)` handler. The threshold defaults to zero remaining items. Choose ``GridPaginationTrigger/display`` to wait for display. The default also accepts prefetch hints. The grid coalesces hints in one main-actor turn and calls the handler after leaving the UIKit callback. Use `willDisplayItem` for synchronous per-card work. Guard against duplicate requests across turns in the store. Cancel outstanding hints on a query reset. To remove an image loader independently, pass `nil` to `prefetch(_:perform:)`.

## Repeat a finished collection

Submit a finite grid until the last real page. Once no cursor remains, use `GridLayout.loopingGrid(columns:height:)` on the last nonempty section. Pass the original models once. A loop preserves the same logical card beneath each column when it recenters. Upward scrolling can reach the preceding sections. If the aligned window would need more than 16,384 additional identifiers, the grid displays every original once. The limit includes viewport padding. The section suppresses near-end signals in either mode, even before the first layout pass.

On touch platforms, configure `GridLoopingRailCell` in a full-width row. Each row has an independent repetition mode. Forward mode keeps the initial left boundary. Bidirectional mode starts in the middle. Finite mode keeps both edges. Store the leading slot to restore a recycled row. The parent sees the whole row as one placement. Native rails offer per-card impression tracking and directional TV focus.

## Navigate by placement

Call `scroll(toSection:slotID:animated:)` with a section ID and an optional slot. The grid looks up the current placement after pending updates. A missing target returns false when requested. A target that disappears before animation completion is ignored.

For nonanimated insertions above the viewport, opt into reading position preservation. It tracks one vertical item while the user is at rest. Enable `preservesRailPositions` to follow the slot nearest each rail's leading inset. Read `railPositions` before leaving the screen and pass the dictionary to `restoreRailPositions(_:)` on a replacement grid. Each rail uses its own section ID and slot ID. Restoration is card-aligned and deferred for offscreen sections. UIKit clamps the offset near the end. A removed slot is discarded.

## Act on a placement

Use the single-argument `onSelect` handler to receive a ``GridSelection``. Its model, section and item positions describe the snapshot active at the time of the primary action. Indices start at zero. Empty sections and repeated copies do not advance these logical indices. Use section and slot IDs across updates. A queued screen can have a different order.

## Measure a visible placement

Call `onImpression(minimumVisibleFraction:minimumDuration:perform:)` to start a new session. The default requires at least half the cell area for one continuous second. Each pair of section and slot is delivered once. Reconfiguration and reuse do not start a new session. Use `resetImpressions()` for a new screen visit and pass a nil handler to stop measuring.

Measurement samples visible cells on the main actor. It accounts for the adjusted viewport, clipping ancestors and the window, including partially visible cards on a rail. Measurement stops when the grid leaves its window or the scene becomes inactive. A ``PlateaController`` also pauses measurement from `viewWillDisappear` until `viewDidAppear`. It cannot infer arbitrary overlays or occlusion between samples. Set `isImpressionTrackingPaused` when presenting an overlay. This interrupts pending time while preserving delivered placements. The app supplies consent, identity, storage and transport.

## Verify the resulting snapshot

The command-line example places one coffee in both the featured shelf and the catalog. Each section owns its own slots, so the two placements are distinct. Run `swift run GridExample` to print the section IDs and slot order.

@Snippet(path: "main", slice: "snapshot")
