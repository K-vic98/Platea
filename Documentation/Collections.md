# Work with a collection

Start with the [UIKit list](../README.md#show-a-list-in-uikit). The snippets below use its `Product` model and grid. A horizontal row of cards is called a rail.

## Embed a grid

Use `PlateaGridView` inside an existing screen. This version of the [UIKit list](../README.md#show-a-list-in-uikit) uses Auto Layout. Call it once after creating the container.

```swift
@MainActor
func embedCatalog(in container: UIView, products: [Product]) throws -> PlateaGridView {
    let grid = PlateaGridView()
    try grid.register(Product.self, cell: UICollectionViewListCell.self) { cell, product in
        var content = cell.defaultContentConfiguration()
        content.text = product.name
        cell.contentConfiguration = content
    }
    try grid.render([GridSection(id: "coffee", layout: .list, items: products)])
    grid.translatesAutoresizingMaskIntoConstraints = false
    container.addSubview(grid)
    NSLayoutConstraint.activate([
        grid.topAnchor.constraint(equalTo: container.topAnchor),
        grid.leadingAnchor.constraint(equalTo: container.leadingAnchor),
        grid.trailingAnchor.constraint(equalTo: container.trailingAnchor),
        grid.bottomAnchor.constraint(equalTo: container.bottomAnchor)
    ])
    return grid
}
```

Keep the grid and call `render` when products change. Customize `grid.collectionView` while leaving its delegate, prefetch data source and diffable data source in place.

## Use a full screen

Present `PlateaController` or push it onto a navigation stack. The controller creates its root `gridView` on first access. It shares the grid's registrations, snapshot and scroll position. A function that only configures or updates content can take `any PlateaGrid`.

| Host | Impression tracking | Prefetch cancellation |
| --- | --- | --- |
| `PlateaGridView` | While attached to a window | When detached |
| `PlateaController` | From `viewDidAppear` until `viewWillDisappear` while attached | On detachment or `viewDidDisappear` |

Tracking is opt-in. Pause it with `isImpressionTrackingPaused` while an overlay covers the grid. If you retain the grid after releasing its controller, you can embed it again. It keeps its handlers and impression history. The controller's [pull-to-refresh action](Loading.md) is cancelled, so install a new one if needed.

## Choose a layout

| Layout | Typical content |
| --- | --- |
| `.grid(compact: 2, regular: 4, height: 240)` | A fixed-height product grid |
| `.posters(compact: 1, regular: 2, landscape: 3, aspectRatio: 1.3)` | Cards with a fixed width-to-height ratio. The optional landscape count applies to regular width when the container is wider than tall. |
| `.loopingGrid(columns: 2, height: 236)` | A repeating final section after the last real page |
| `.rail(width: 160, height: 220)` | Horizontally scrolling recommendations |
| `.rail(width: 300, height: 220, scrolling: .groupPagingCentered)` | Centered artwork with adjacent cards peeking in |
| `.custom("screenings")` | A registered native section built from the current layout environment |
| `.fullWidth(height: 64)` | A single action across the screen |
| `.fitted(estimatedHeight: 120)` | A cell that measures its own content and supplies its margins |
| `.list` | System rows using `UICollectionViewListCell` |

## Customize a section or open a detail

See [Layouts and transitions](Layouts.md) for a complete registration, pinned headers, footers, backgrounds, visible-item effects and live transition sources. In Beans, try **Shop → More → Demo → Cinema**. Swipe the featured shelf, open a film and return. The [iOS demo](../Examples/Marketplace/App/Cinema/CinemaController.swift) uses the system zoom on iOS 18 and later. [BeansTV](../Examples/Marketplace/TVApp/Cinema/TVCinema.swift) uses a native TVUIKit shelf and remote focus.

## Measure a grid

Each section accepts a `spacing:` override. Use the same value to measure artwork before rendering. The default horizontal inset is 16 points per side with an 8-point gap. Self-sizing sections and system lists default to zero outer spacing.

```swift
let spacing = GridSpacing(horizontalInset: 20, itemGap: 12)
let width = spacing.columnWidth(in: 390, columns: 2)
let layout = GridLayout.grid(compact: 2, regular: 4, height: 240)
let section = GridSection(id: "coffee", layout: layout, items: products, spacing: spacing)
```

Here, two 20-point insets and a 12-point gap leave 338 points for two columns, or **169 points per item**. Use `layout.itemWidth(in:regular:landscape:spacing:)` when the column count depends on size class. Both helpers return nil if the available width cannot accommodate the requested grid. See [geometry limits](Layouts.md#geometry-limits).

## Update safely

The grid skips the diffable update when the new snapshot equals the one on screen. The same check handles screens submitted from UIKit or SwiftUI. Layout changes, item moves and content edits still take effect. A queued scroll resolves when the last update completes.

- Give every section a stable, unique ID. Each `slotID` identifies one placement within a section. Two sections can show the same product. Give repeated placements within one section distinct slot IDs.
- For a model you own with a unique string `id`, add `GridItemModel` alongside `Identifiable`. The default `slotID` uses `id`. For an existing `Sendable` value, use `GridItemAdapter(value, slotID: slot, content: key)` with an equatable key covering all display and prefetch inputs. See [both approaches](ExistingStore.md).
- The model type is part of cell identity. When the type and placement stay the same, changed values trigger reconfiguration. Include every visible property in equality. A change of type replaces the cell.
- Empty sections reserve their IDs but take up no space. Duplicate IDs throw `GridError`. For nonempty sections, an invalid layout or missing registration also rejects the snapshot. During an active update the grid keeps only the newest pending screen.
- Set `preservesReadingPosition` to keep a visible vertical item stationary during nonanimated updates at rest. Test reordering and resizing with your own layouts. Turn on `preservesRailPositions` separately for horizontal sections.

## Animate a replacement

You can prepare a `GridSnapshot` on any actor. Call `render` on the main actor. Platea skips the animation when Reduce Motion is on.

```swift
let snapshot = try GridSnapshot(sections)
try grid.render(snapshot, animated: true)
```

Keep the old snapshot while a request is pending. Apply the complete replacement in one call. UIKit handles insertions, removals and moves. A new price at the same slot reconfigures the retained cell. Only submit placeholders when the app actually needs them. [Beans](../Examples/Marketplace/README.md) includes a reversible shelf update and a separate skeleton preview.

## Support focus and activation

A tap, keyboard activation or remote press reaches the existing `onSelect` closure through UIKit’s primary action. Moving focus alone does not open a detail. Set `collectionView.allowsFocus` on a keyboard-enabled screen. Use `canFocusItem` to skip decorative placements. The system’s focus settings still apply, including while editing.

Platea remembers the focused identity across insertions. Supply the label, value, traits and any additional actions in the cell configuration. Keep keyboard shortcuts in the app’s responder chain. See the [platform guide](Platforms.md) and [Beans shortcuts](../Examples/Marketplace/README.md).

For analytics, use `onSelect: { selection in … }` with either `register` or `registerHosting`. Both methods supply a `GridSelection` containing `model`, `sectionID`, `slotID`, `sectionIndex` and `itemIndex`. Both indices are zero-based and belong to the active snapshot at activation. Empty sections are omitted. Copies in a looping grid share one logical item index. Use stable IDs to look up later store state.

## Jump to a section or item

```swift
grid.scroll(toSection: "coffee")
let found = grid.scroll(toSection: "coffee", slotID: "nyeri", animated: false)
```

The method returns false if the latest accepted screen lacks the target. During updates, the last accepted scroll resolves again after pending screens finish. It ignores a target removed in the meantime. Scrolling is vertical. Use a heading section as the target when the heading should remain visible.

## Restore a horizontal rail

Set `grid.preservesRailPositions = true` before the first render. Built-in rails follow the card nearest the leading inset, or the center for `.groupPagingCentered`. Read `grid.railPositions` to save a section-to-slot dictionary. Pass it to `grid.restoreRailPositions(saved)` on a new grid. Offscreen rails wait until displayed. Restoration aligns a card and can clamp near the end. Exact pixel offsets between cards are not stored. Clear saved positions when the content scope changes.

## Observe impressions

```swift
@MainActor
func observeViews(_ grid: any PlateaGrid, record: @escaping @MainActor (GridImpression) -> Void) {
    grid.onImpression(minimumVisibleFraction: 0.5, minimumDuration: .seconds(1), perform: record)
}
```

Tracking is opt-in. The default requires at least half the cell area to remain visible for one uninterrupted second. The event includes section ID, slot ID, measured fraction and elapsed duration. The same product in two sections can qualify twice. A prefetched cell cannot qualify on prefetch alone. The handler fires once per placement per session.

Call `resetImpressions()` to begin another session or `onImpression(perform: nil)` to stop. The client owns consent, identifiers and analytics delivery. No events leave the demo. This is sampled geometry, including the viewport, clipping ancestors and window. Set `isImpressionTrackingPaused` under a covering overlay. If a callback pauses tracking, the remaining cards must qualify for a fresh interval after resume. Cards already reported stay counted. Tracking pauses on detachment, controller disappearance or scene deactivation. Very brief changes between samples and unrelated covering windows are outside the measurement.

## Repeat content

For a fixed catalog, [repeat a grid or a rail](Repetition.md) without appending duplicate items. For a list that still has more pages, use [paging](Paging.md).
