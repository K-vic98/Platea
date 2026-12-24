# Show a collection in SwiftUI

Select `PlateaSwiftUI`. It builds `Platea` automatically. This example imports both modules to use `GridSection` and `PlateaView`. If your build checks direct imports, declare both products on the target. Paging is optional.

Use `PlateaView` to embed a collection in SwiftUI. The first example below handles taps. The second just displays its sections.

To show a SwiftUI row in UIKit, import `PlateaSwiftUI` and call `registerHosting` on a `PlateaGridView` or `PlateaController`. Both get this method through `PlateaGrid`.

```swift
import Platea
import PlateaSwiftUI
import SwiftUI

struct Product: GridItemModel {
    let slotID: String
    let name: String
}

struct Catalog: View {
    let products: [Product]
    let isInitialRequest: Bool
    let select: @MainActor (Product) -> Void
    let report: @MainActor (any Error) -> Void

    var body: some View {
        let section = GridSection(id: "coffee", layout: .fitted(estimatedHeight: 52), items: products)
        PlateaView([section], onAction: select, onError: report) { grid, send in
            try grid.registerHosting(Product.self) { product in
                Text(product.name).font(.body).padding()
            } onSelect: { selection in
                send(selection.model)
            }
        }
        .loading(isInitialRequest)
    }
}

struct ReadOnlyCatalog: View {
    let sections: [GridSection]
    let report: @MainActor (any Error) -> Void

    var body: some View {
        PlateaView(sections, onError: report) { grid in
            try grid.registerHosting(Product.self) { Text($0.name) }
        }
    }
}
```

## Keep actions and values current

Registration runs once per SwiftUI identity. Send actions through the provided closure so events reach the latest handler. Pass changing values through models. A hosted row has its own SwiftUI hierarchy. Supply any custom environment dependencies it needs explicitly.

## Refresh and animate

On iOS, apply `.refreshable` to the collection for pull-to-refresh. On Apple TV, offer an explicit action instead. Wrap a state change in `withAnimation` to request UIKit diffable animations. UIKit supplies the timing. Initial display, Reduce Motion and transactions with animations disabled skip animation. Invalid snapshots keep the last valid screen. The error handler runs asynchronously. Change the view identity to replace registrations after a configuration error.

Run **BeansSwiftUI** in [the example project](../Examples/Marketplace/README.md) or open the [SwiftUI preview](../Examples/Marketplace/SwiftUIApp/Catalog/CoffeeCatalog.swift). The **Marketplace** scheme uses UIKit throughout.
