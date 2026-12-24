# Repeat a finished grid or a horizontal row

Use a finite layout if you still expect more data. Once the last page arrives, you can repeat a catalog or let people browse a horizontal row in either direction. Try **Shop → More → Demo → Repeat catalog** in [Beans](../Examples/Marketplace/README.md).

## Vertical grid

Choose a finite layout during loading, failure and retry. Switch the last section to a looping grid only after the final cursor. A heading remains reachable by scrolling up. Use integral row heights where possible. Update columns and row height when the available width changes.

```swift
import Platea
import UIKit

@MainActor
func catalog(_ cards: [any GridItemModel], complete: Bool) -> GridSection {
    let layout: Platea.GridLayout = complete
        ? .loopingGrid(columns: 2, height: 236)
        : .grid(compact: 2, regular: 2, height: 236)
    return GridSection(id: "catalog", layout: layout, items: cards)
}
```

## Horizontal row on iOS

Use a separate `GridLoopingRailCell` for each full-width row. Choose its repetition independently. Keep the inner card registration outside the cell provider. Store a leading slot by section ID in the client to restore the location after reuse. Pass it back as `leadingSlotID`.

```swift
import Platea
import UIKit

struct Tile: GridItemModel {
    let slotID: String
    let title: String
}

@MainActor
func configureShelf(_ cell: GridLoopingRailCell, tiles: [Tile],
                    registration: UICollectionView.CellRegistration<UICollectionViewListCell, Tile>,
                    open: @escaping @MainActor (Tile) -> Void) {
    cell.configure(items: tiles, width: 148, repetition: .forward,
                   registration: registration, onSelect: open)
}
```

| Mode | Left boundary | Right boundary |
| --- | --- | --- |
| `.finite` | First card | Last card |
| `.forward` | Starts at the first card and can return to a real left edge | Repeats |
| `.bidirectional` | Repeats | Repeats |

The rail component defaults to bidirectional repetition. Standard sections stay finite. A single item, VoiceOver and Switch Control use a finite presentation. On Apple TV use native finite rails. The nested collection handles its own selection. Outer collection impressions, prefetch and focus refer to the full-width row. Use a standard rail when those features must operate on each individual card.

## Position and impressions

A finite rail clamps its leading index at the last card, even when the viewport is narrower than one card. Only an active loop wraps the index. For a repeating grid, the largest visible fraction among the copies of one placement determines eligibility at each sample. Fractions from separate copies never add up. The timer belongs to the logical placement.

## How many copies are created?

A repeat period must align the same item in each column. For five cards and two columns this takes five rows, or ten positions. With six columns and seven items it takes seven rows. The window reserves extra rows around the viewport. Physical identifiers may outnumber logical items. Their count depends on content, geometry and column count, and stays constant across repeated laps at a fixed size. A change to the viewport can resize it. Paging state holds one copy of each unique response item.

**Replica budget.** The current renderer allows up to 16,384 additional identifiers, including the rows reserved around the viewport. The budget applies only to extra copies. A complete period occupies a multiple of the least common multiple of the card and column counts. For 10,001 cards in six columns, one period alone takes 60,006 positions. This section therefore displays all 10,001 originals once in source order. A larger catalog that fills whole rows can still repeat.

Platea also uses a single pass for unsupported viewport geometry. The final section keeps its logical selection indices and suppresses `onNearEnd` in both modes. A new snapshot or viewport can restore repetition when a complete window fits. Choose a finite grid if the last page must always have a visible end.
