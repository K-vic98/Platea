# Layouts and transitions

[Cinema on iPhone](../Examples/Marketplace/App/Cinema/CinemaController.swift) and [Cinema on Apple TV](../Examples/Marketplace/TVApp/Cinema/TVCinema.swift) share a small film catalog. The apps choose the geometry, artwork, navigation and focus treatment. Platea owns registration, stable placement IDs and diffable updates.

[View the iPhone screenshot](Beans-Cinema.png) · [View the Apple TV screenshot](Beans-Cinema-TV.png)

## Keep a card ratio across window sizes

Use `.posters(compact: 1, regular: 2, landscape: 3, aspectRatio: 1.3)` to size cards by width. The ratio is width divided by height. As with `.grid`, compact width always uses the compact count. At regular width, a wide container uses the optional landscape count and a square or tall container uses the regular count. Omitting `landscape` keeps the regular count in either shape. The effective collection size can change independently of device orientation.

With 844 points of effective width, 16-point horizontal insets and 16-point gaps, three columns give each card 260 points of width and 200 points of height. Use the same `GridSpacing` when calculating `itemWidth`. See the [complete configuration](ExistingStore.md).

## Geometry limits

Platea checks every nonempty section before applying a snapshot. All column counts, including overrides for other window sizes, must be valid. A failed check throws `GridError.invalidLayout` with the section ID and leaves the active and queued screens intact.

| Input | Supported range, inclusive |
| --- | --- |
| Adaptive grid and poster columns | 1 to 1,024 |
| Looping grid columns | 1 to 64 |
| Built-in widths, heights, estimates, poster ratios and measurement container widths | 0.000001 to 1,000,000 |
| Looping row height and nested rail card width | 1 to 1,000,000 points |
| Insets and gaps | 0 to 1,000,000 points |

These are defensive limits in Platea. Choose sizes appropriate to the actual viewport. The width helpers return `nil` for invalid input or insufficient space. For poster rows, Platea clamps the height computed from the current width and ratio to 1 through 1,000,000 points. A temporary narrow window can still use a one-point fallback column width.

A header or footer requires an absolute or estimated height in the built-in range. The standalone `configure` methods on `GridLoopingRailCell` and `GridCarouselCell` ignore invalid geometry and retain their previous configuration. Check both page dimensions and the total height including the top inset before configuring a carousel. The client owns geometry produced by a custom layout factory.

## Start with a native rail

| `GridRailScrolling` | Where scrolling settles |
| --- | --- |
| `.continuous` | Any offset |
| `.continuousGroupLeadingBoundary` | The leading edge of a group |
| `.paging` | A page the width of the viewport |
| `.groupPaging` | One group at a time |
| `.groupPagingCentered` | A group in the center |

Each built-in rail has one card per group. Use `scrolling: .groupPaging` to snap to groups. Omit the argument for continuous scrolling. Exhaustive switches must now handle `.custom` and bind a scrolling mode in the rail pattern.

Set `preservesRailPositions` to follow the centered slot in a centered rail and the leading slot in other rails. Restoration follows identity through insertion and resizing. UIKit can clamp at the ends. This behavior applies to built-in rails. Custom layouts can use any number of items per group and own their scroll policy.

## Register a section

The example uses a standard rail and a custom two-row shelf. Install registrations once on a fresh controller. Reuse the returned `GridLayout` in your sections. The factory belongs to that controller, so a different controller needs its own registration. With SwiftUI, do this inside the configuration closure of `PlateaView`.

```swift
import Platea
import UIKit

struct Screening: GridItemModel {
    let slotID: String
    let title: String
}

@MainActor
func makeScreenings(_ movies: [Screening]) throws -> PlateaController {
    let grid = PlateaController()
    grid.preservesRailPositions = true
    try grid.register(Screening.self, cell: UICollectionViewListCell.self) { cell, movie in
        var content = cell.defaultContentConfiguration()
        content.text = movie.title
        cell.contentConfiguration = content
    }
    let double = try grid.registerLayout("double") { context in
        let width = min(360, context.environment.container.effectiveContentSize.width * 0.8)
        let size = NSCollectionLayoutSize(
            widthDimension: .fractionalWidth(1), heightDimension: .absolute(64))
        let rows = min(context.itemCount, 2)
        let gap = context.spacing.rowGap
        let group = NSCollectionLayoutGroup.vertical(
            layoutSize: .init(widthDimension: .absolute(max(1, width)),
                heightDimension: .absolute(64 * CGFloat(rows) + gap * CGFloat(rows - 1))),
            repeatingSubitem: NSCollectionLayoutItem(layoutSize: size), count: rows)
        group.interItemSpacing = .fixed(gap)
        let section = NSCollectionLayoutSection(group: group)
        section.interGroupSpacing = context.spacing.itemGap
        section.orthogonalScrollingBehavior = .continuousGroupLeadingBoundary
        return section
    }
    grid.onVisibleItemsChange(in: "featured") { items, offset, environment, reduced in
        let center = offset.x + environment.container.effectiveContentSize.width / 2
        for item in items where item.representedElementCategory == .cell {
            let distance = min(1, abs(item.center.x - center) / max(1, item.bounds.width))
            item.alpha = reduced ? 1 : 1 - 0.25 * distance
        }
    }
    try grid.render([
        GridSection(id: "featured", layout: .rail(width: 260, height: 100,
            scrolling: .groupPagingCentered), items: Array(movies.prefix(3))),
        GridSection(id: "all", layout: double, items: movies)
    ])
    return grid
}
```

Only the key travels in the snapshot. The factory runs on the main actor and receives the section ID, logical item count, spacing and UIKit environment. Use the effective container size and return a fresh section each time. Apply the spacing you need. `itemWidth` returns nil for custom geometry. A count, key or spacing change invalidates custom geometry. If external inputs change, invalidate the layout explicitly.

The grid validates nonempty sections before replacing the current or pending screen. An empty key is invalid. Missing and duplicate registrations produce `GridError.unregistered("layout:…")` and `GridError.alreadyRegistered("layout:…")`. The client is responsible for a valid native layout. Reserve custom layouts for finite content. Reading-position preservation skips custom anchors because their scroll axis is unknown.

## Add a heading, footer or background

Register one reusable view per section edge with `registerBoundary`. Choose `.header` or `.footer`, set `pinned: true` to keep it visible and use the provided section to update the view. Configuration can repeat on an existing view. Keep it idempotent. A native background decoration uses `registerBackground`. It belongs to the layout and receives no model. Keep the controller's data source and compositional layout attached. A factory must not introduce additional supplementary kinds that require their own provider.

Use `height: .estimated(60)` with constraints for self-sizing content. For scroll effects, use exact sizes throughout the collection, including boundaries. On tested UIKit versions a single estimated element can prevent changes to visible attributes, even in a different section. Keep observers read-only on those screens. The [Cinema test](../Examples/Marketplace/Tests/Cinema/CinemaLayoutTests.swift) checks the displayed cell's scale and alpha.

Platea records the built-in rail position first, runs any native handler supplied by the factory and then calls the section observer. The callback runs during layout. Use the current offset to assign absolute effects each time. Restore identity and full opacity when Reduce Motion is on. Pass nil to stop observing. Use `onImpression` for exposure measurement.

## Resolve artwork at transition time

Use the section and slot delivered by the selection handler. A cell can conform to `GridTransitionSourceProviding` and return its own image view. Cells without a provider supply the entire cell. Resolve again on dismissal. Do not retain the cell or its index path.

A provider can return `nil` while its artwork loads. Platea also returns `nil` for an unrelated view, hidden or fully transparent artwork, or a view with no visible area after clipping by its ancestors. Partially visible artwork remains eligible.

```swift
@MainActor
func openMovie(_ detail: UIViewController, from grid: PlateaController,
               section: String, slot: String) {
    let animated = !UIAccessibility.isReduceMotionEnabled
    if #available(iOS 18, *), animated {
        detail.preferredTransition = .zoom(sourceViewProvider: { [weak grid] _ in
            grid?.transitionSource(in: section, slotID: slot)
        })
    }
    grid.navigationController?.pushViewController(detail, animated: animated)
}
```

The [system zoom](https://developer.apple.com/documentation/uikit/enhancing-your-app-with-fluid-transitions) is selected in the iOS app. On iOS 16 and 17 the demo uses a standard navigation push. On Apple TV the client uses [TVUIKit](https://developer.apple.com/documentation/tvuikit/tvmediaitemcontentconfiguration-swift.struct) and changes the preview when focus moves. Only activation opens a detail.

A repeated grid prefers the last activated physical copy while it remains visible, then the closest visible copy. A removed or offscreen placement yields nil. For nested content, resolve the outer row with `visibleCell(in:slotID:)`, then call `GridLoopingRailCell.transitionSource(for:)` with the inner slot. With `GridCarouselCell.transitionSource(at:)`, translate the movie ID to the current logical page index on each lookup. Neither helper scrolls or creates a new cell.
