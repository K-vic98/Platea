# Platea

[![Swift versions on Swift Package Index](https://img.shields.io/endpoint?url=https%3A%2F%2Fswiftpackageindex.com%2Fapi%2Fpackages%2FK-vic98%2FPlatea%2Fbadge%3Ftype%3Dswift-versions)](https://swiftpackageindex.com/K-vic98/Platea)
[![Platforms on Swift Package Index](https://img.shields.io/endpoint?url=https%3A%2F%2Fswiftpackageindex.com%2Fapi%2Fpackages%2FK-vic98%2FPlatea%2Fbadge%3Ftype%3Dplatforms)](https://swiftpackageindex.com/K-vic98/Platea)

[![SwiftPM compatible](https://img.shields.io/badge/SwiftPM-compatible-5468D4)](#installation)
[![CI](https://github.com/K-vic98/Platea/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/K-vic98/Platea/actions/workflows/ci.yml)
[![MIT license](https://img.shields.io/badge/license-MIT-21866A)](LICENSE)

**Build a catalog in UIKit or SwiftUI without tracking index paths by hand.** Send Platea your sections in display order. When a film moves or a price changes, send them again. Platea updates the collection view.

| Environment | [Support](Documentation/Platforms.md#platform-coverage) |
| --- | --- |
| Toolchain | Xcode 16+, Swift 6 |
| iOS 16+, iPadOS 16+ | UIKit and SwiftUI |
| tvOS 16+ | UIKit and SwiftUI with remote focus |
| Native macOS 13+ | Models, snapshots and paging. No Platea UI. |
| Mac Catalyst 16+ | UIKit and SwiftUI for iPad apps on Mac (build verified only) |
| visionOS 1+ | UIKit and SwiftUI (build verified only) |
| Third-party dependencies | None |

[Install Platea](#installation) and start with [UIKit](#show-a-list-in-uikit), [SwiftUI](Documentation/SwiftUI.md) or [paging on its own](Documentation/Paging.md). See the [FAQ](#faq) for common issues.

## Two demos on iPhone

| [Beans](Examples/Marketplace/SwiftUIApp/Catalog/CoffeeCatalog.swift) | [Cinema](Examples/Marketplace/App/Cinema/CinemaController.swift) |
| :---: | :---: |
| Coffee catalog in SwiftUI | Film gallery in UIKit |
| <img src="Documentation/Beans-SwiftUI.png" width="220" alt="Beans on iPhone with coffee search, sorting, tasting notes and prices"> | <img src="Documentation/Beans-Cinema.png" width="220" alt="Cinema on iPhone with a featured film and a two-column poster grid"> |
| Run `BeansSwiftUI` | Run `Marketplace` with `-cinema` |

[Run the demos offline](Examples/Marketplace/README.md#run), [watch a shelf update (MP4)](Documentation/Beans-Shelf.mp4) or [see both on Apple TV](#apple-tv).

## Installation

In Xcode, choose **File → Add Package Dependencies** and enter `https://github.com/K-vic98/Platea.git`. Select **Up to Next Minor Version** starting at `0.1.0`, then add the products your target uses.

In a Swift package, use `.package(url: "https://github.com/K-vic98/Platea.git", .upToNextMinor(from: "0.1.0"))`. For paging alone, add `.product(name: "PlateaPaging", package: "Platea")` to your target's dependencies.

| Product | Use it for | Depends on |
| --- | --- | --- |
| `Platea` | UIKit lists, grids and horizontal shelves | - |
| `PlateaSwiftUI` | SwiftUI screens and hosted cells | `Platea` |
| `PlateaPaging` | Pagination, refresh and retries in any UI | - |

Your app owns its store, network client and page requests. Paging is optional and works on its own.

<details>
<summary>Use a local checkout in Package.swift</summary>

If your app and Platea are in sibling folders, use `.package(path: "../Platea")`. In Xcode, select **Add Local** and open the folder containing Platea’s `Package.swift`.

The API may change before 1.0. Check the [changelog](CHANGELOG.md) before updating.

</details>

## Show a list in UIKit

| Where the catalog lives | Start with | Example |
| --- | --- | --- |
| Inside an existing screen | `PlateaGridView` | [Cinema](Examples/Marketplace/App/Cinema/CinemaController.swift) |
| On its own screen | `PlateaController` | [Apple TV](Examples/Marketplace/TVApp/Application/TVScene.swift) |
| In a SwiftUI hierarchy | `PlateaView` | [Beans](Documentation/SwiftUI.md) |

To put a list below a search bar, pass the view that should contain it to `addCatalog(to:)`. The list fills that view and resizes with it.

```swift
import Platea
import UIKit

struct Product: GridItemModel {
    let slotID: String
    let name: String
}

@MainActor
func addCatalog(to container: UIView) throws(GridError) -> PlateaGridView {
    let grid = PlateaGridView(frame: container.bounds)
    grid.autoresizingMask = [.flexibleWidth, .flexibleHeight]
    try configureCatalog(grid) { product in print(product.name) }
    container.addSubview(grid)
    return grid
}

@MainActor
func configureCatalog(_ grid: any PlateaGrid, open: @escaping @MainActor (Product) -> Void) throws(GridError) {
    try grid.register(Product.self, cell: UICollectionViewListCell.self) { cell, product in
        var content = cell.defaultContentConfiguration()
        content.text = product.name
        cell.contentConfiguration = content
    } onSelect: { selection in
        open(selection.model)
    }

    let products = [
        Product(slotID: "guji", name: "Ethiopia Guji"),
        Product(slotID: "nyeri", name: "Kenya Nyeri")
    ]
    try grid.render([GridSection(id: "coffee", layout: .list, items: products)])
}
```

Keep the returned grid for updates. Tap a row to print the coffee name. For constraints, see [Embed a grid](Documentation/Collections.md#embed-a-grid).

For a separate screen, pass a `PlateaController` to the same function. Both UIKit types conform to `PlateaGrid`.

```swift
@MainActor
func showCatalog(from presenter: UIViewController) throws(GridError) {
    let screen = PlateaController()
    screen.title = "Coffee"
    try configureCatalog(screen) { [weak screen] product in
        screen?.title = product.name
    }
    presenter.present(UINavigationController(rootViewController: screen), animated: true)
}
```

Tap **Kenya Nyeri** to change the navigation title. The screen's `gridView` owns the cells and snapshot. Register each model once, through either the screen or its grid.

## Updating a screen

A product ID identifies the coffee. Its `slotID` identifies one placement within a `GridSection`. Two sections can show the same coffee using the same slot ID.

```text
Section    →  Slot  →  Model          →  Cell
featured      guji     Ethiopia Guji     Featured card
catalog       guji     Ethiopia Guji     List row
```

Call `try grid.render(sections, animated: true)` on the same grid with all sections. A failed update leaves the last valid snapshot visible.

| Change | What to send |
| --- | --- |
| Change a title | New text, same section ID, slot ID and model type |
| Move a row | Same `slotID`, new order |
| Repeat a product within one section | A distinct `slotID` for each placement |

<details>
<summary>Try it in Terminal on macOS 13+</summary>

Run `swift run GridExample` from the package root. The [example](Examples/CLI/main.swift) retries a page, merges a duplicate and prints the slots in each section.

```text
featured: guji
catalog: guji, nyeri, huila
```

</details>

## Guides

| Task | Start here | Also see |
| --- | --- | --- |
| Build a screen | [Collections](Documentation/Collections.md) | [SwiftUI](Documentation/SwiftUI.md) |
| Customize a layout | [Headers and zoom transitions](Documentation/Layouts.md) | [Looping rows](Documentation/Repetition.md) |
| Load data | [Placeholders and refresh](Documentation/Loading.md) | [Paging](Documentation/Paging.md) |
| Migrate an existing screen | [Connect a store](Documentation/ExistingStore.md) | [Adapt a model](Documentation/ExistingStore.md#reuse-a-model-from-another-module) |

Using `UICollectionViewDiffableDataSource`? Map your IDs to stable strings and build `GridSection` values where you currently build a snapshot. Platea owns the collection’s data source in both UIKit variants.

Browse the DocC guides for [Platea](Sources/Platea/Platea.docc/Platea.md), [PlateaSwiftUI](Sources/PlateaSwiftUI/PlateaSwiftUI.docc/PlateaSwiftUI.md) and [PlateaPaging](Sources/PlateaPaging/PlateaPaging.docc/PlateaPaging.md), or [build the API reference](CONTRIBUTING.md#documentation-and-api).

## Apple TV

**[Beans](Examples/Marketplace/TVApp/Catalog/TVCatalog.swift)** - Run `BeansTV` and move between the Filter, Espresso and Decaf shelves. Select a coffee to open the brewing guide.

<img src="Documentation/Beans-TV.png" width="800" alt="Beans on Apple TV with Ethiopia Guji selected on the Filter shelf above the Espresso shelf">

**[Cinema](Examples/Marketplace/TVApp/Cinema/TVCinema.swift)** - Run `BeansTV` with `-cinema`. Move focus along the row of short films to change the preview.

<img src="Documentation/Beans-Cinema-TV.png" width="800" alt="Cinema on Apple TV with The Rift in focus and a row of short films">

## FAQ

**Why does a row still show the old title?**<br>
Platea skips the update if the models compare equal. Include the title in [model equality](Documentation/Collections.md#update-safely).

**What does `alreadyRegistered` mean?**<br>
The grid already has a registration for that type or key. [Register once](#show-a-list-in-uikit), then call `render` for updates.

**How do I keep my scroll position?**<br>
Set `preservesReadingPosition` for nonanimated vertical updates at rest. For [horizontal shelves](Documentation/Collections.md#restore-a-horizontal-rail), set `preservesRailPositions` before the first render.

**How do I cancel loading when leaving the screen?**<br>
Cancel your request task and send `.cancel` to the page or section state to [ignore late responses](Sources/PlateaPaging/PlateaPaging.docc/LoadingSections.md#own-the-lifetime).

[Ask a question](https://github.com/K-vic98/Platea/issues) or [report a bug](https://github.com/K-vic98/Platea/issues/new?template=bug.yml). For vulnerabilities, follow the [security policy](SECURITY.md).

Platea is available under the [MIT license](LICENSE). See [Contributing](CONTRIBUTING.md) to get involved.
