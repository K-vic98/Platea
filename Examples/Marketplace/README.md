# Beans

Explore the same coffee catalog in UIKit, SwiftUI and tvOS. The apps use fictional products, draw their own artwork and run offline. Favorites and cart changes last until you quit. Checkout is simulated.

## Run

From the package root, generate the project with XcodeGen 2.42.0 and open it in Xcode. The apps depend on the local package at `../..`.

```sh
cd Examples/Marketplace
xcodegen generate --spec project.yml
open Marketplace.xcodeproj
```

Choose a scheme and run it on a matching simulator.

| Scheme | Try this first |
| --- | --- |
| **Marketplace** on iOS | Open Shop, save a coffee and find it in Favorites. Use [MarketTabs](App/Application/MarketTabs.swift) for a UIKit preview on iOS 17 or later. |
| **BeansSwiftUI** on iOS | Search for a coffee and open the [brewing guide](SwiftUIApp/Coffee/CoffeeSheet.swift). |
| **BeansTV** on tvOS | Move between shelves with the remote and open a coffee. |

[Source guide](#how-it-works) · [Keyboard shortcuts](#keyboard-and-accessibility) · [UI tests](Testing.md#automated-journeys)

## Cinema

Open **Shop → More → Demo → Cinema** or pass `-cinema` to **Marketplace** or **BeansTV** under **Run → Arguments**. All nine shorts are fictional. [CinemaArt.swift](Shared/Cinema/CinemaArt.swift) draws their posters locally. The example demonstrates navigation and focus with still artwork. It contains no video playback.

- On iPhone, swipe the centered rail, tap an image and go back. Scroll the grid under its pinned heading. The [Cinema screen](App/Cinema/CinemaController.swift) embeds a `PlateaGridView` directly, uses zoom when available and respects Reduce Motion.
- On Apple TV, move right to change the [preview](TVApp/Cinema/TVCinema.swift). Select opens a synopsis. Close it to restore focus.

See [Layouts and transitions](../../Documentation/Layouts.md) for the registration and identity rules.

## Compare request and presentation policies

Open **Shop → More → Demo → Discover collections** or run **Marketplace** with the launch argument `-discover`. The screen contains three independent shelves with local delays. Decaf finishes first in parallel mode. Filter coffee always belongs at the top. Each shelf uses the same standard cells as the main catalog.

1. Open the ellipsis menu. Choose **Parallel** or **One at a time** under **Requests**, then **As ready** or **All at once** under **Display**. Each choice replays the load. **Replay loading** repeats it without changing settings.
2. With the default settings, Decaf, Espresso and Filter coffee become available in that order. With **All at once**, a single result snapshot replaces all pending rows. **One at a time** starts requests from the top of the screen.
3. Choose **Fail one shelf** after initial loading. Espresso keeps its previous products. Tap **Try again**. Both other shelves remain interactive. Launch with `-discover -failed-shelf` to start with a failed first request and no cached Espresso products.
4. Scroll both top rails horizontally. Choose **Insert guest coffee**. The first shelf keeps its leading card after insertion. The second keeps its independent position. Choose **Remove guest coffee** to reverse the change.
5. The navigation bar counts placements that remain at least 50% visible for one second. Tap the count to see the last six views and reset the session. A placement is counted once until reset. The demo keeps the events in memory.

[Three loaded shelves](../../Documentation/Beans-Discover.png) · [Retrying a single shelf](../../Documentation/Beans-Retry.png) · [Section loading guide](../../Sources/PlateaPaging/PlateaPaging.docc/LoadingSections.md)

## Open the companion SwiftUI catalog

In the same project choose **BeansSwiftUI**. Open [CoffeeCatalog.swift](SwiftUIApp/Catalog/CoffeeCatalog.swift) and select **Editor → Canvas** to view the **Coffee catalog** preview. Run the scheme on an iOS simulator to exercise the full interaction.

- Use **Sort by** to change the order. The sort control uses a standard collection list cell. Coffee rows use SwiftUI through `registerHosting`.
- Pull to refresh the unfiltered **Featured** shelf. Two rows move, one product changes and a price updates. Pull again to reverse the change. Search and other sort orders reload their matching local products.
- Search for `jasmine`, then `no such coffee`. On iOS 17 and later the SwiftUI catalog uses a system search placeholder. The UIKit marketplace uses system empty states with a recovery button for search, favorites and cart. Both targets have iOS 16 fallbacks.
- Select a coffee to open the brewing guide. Scroll down to load another page. Both targets use the same local model and page state. The UIKit target includes the shopping cart and favorites.

[View the SwiftUI catalog screenshot](../../Documentation/Beans-SwiftUI.png)

## Repeat a finished catalog

Choose **Shop → More → Demo → Repeat catalog** in Grid mode. Scroll through the three real pages. After the last page, keep moving down. Each repeat displays the same 24 products. A change to a favorite applies to every copy. Scroll upward to return to the beginning. Toggle the option off to return to the finite catalog. List mode and assistive navigation use the finite version.

## Watch a live update

On the unfiltered **Featured** shelf tap **Update shelf** in the top left. The action changes only the display model. It keeps the paging state, existing request token and scroll offset intact.

- Ethiopia Guji and Kenya Nyeri trade places.
- Brazil Cerrado leaves the shelf and Rwanda Kivu takes its place. Saved and cart entries remain available.
- Colombia Huila keeps its slot. Its price drops from $16 to $13 and the cart uses the new price.

Tap **Restore shelf** to reverse the operation. In Xcode add `-showcase` under **Run → Arguments Passed On Launch** to play the change, reverse it and preview placeholders automatically. Use the default sort and clear search and filters to re-enable the button.

## Choose a loading presentation

Search, sorting and filtering keep the previous products visible while the next response is pending. The controller applies a single animated snapshot when ready. Pull to refresh keeps the system refresh control. Reduce Motion disables diffable animations.

Choose **More → Demo → Preview skeleton** to simulate a two-second first load. The example registers a noninteractive placeholder model for each visible placement using standard cells and exposes one accessibility label. The product snapshot replaces all temporary IDs. No placeholder type, timer or spinner is built into Platea.

## Try it

1. Scroll through **Shop**. The app loads eight products per page with a short local delay. Pull to refresh.
2. Open **More** (the ellipsis) and switch between **Grid** and **List**. Try changing the sort order. Use the filter button to select **Berry notes**, then search for `Kenya`.
3. Tap a product, select the heart and add it to the cart. Switch to **Favorites** and **Cart**. Use the stepper to change the quantity. At zero the row disappears.
4. Choose **Demo checkout** and confirm. The cart clears and your favorites remain.
5. Under **More → Demo**, choose **Simulate a loading error** and tap **Try again**. Test an empty result by searching for `no such coffee`.
6. Change the system appearance or text size while the shop is open. At accessibility sizes the grid switches to a system list. Narrow columns also fall back to a list.

## Keyboard and accessibility

The UIKit app defines its commands on the tab controller, shop and product screen. The operating system handles movement between focusable items. Focus a product and activate it to open the guide. The title and loading rows on Discover stay outside directional navigation.

| Shortcut | Scope | Action |
| --- | --- | --- |
| ⌘1, ⌘2, ⌘3 | Tabs | Open Shop, Favorites or Cart |
| ⌘F | Shop | Focus search |
| ⌘R | Shop | Refresh the current results |
| ⌘W | Product | Close the guide and keep the search results |

## Apple TV

Select **BeansTV** in the same project and run it on an Apple TV simulator. Use the directional controls to browse Filter, Espresso and Decaf. Select a coffee to read its tasting notes and brewing instructions. Choose **Done** to return to the focused product. The example uses the same catalog and package as the phone apps. It has no checkout flow.

[View the Apple TV screen](../../Documentation/Beans-TV.png) · [Read the platform guide](../../Documentation/Platforms.md)

## How it works

Start in [UIKit](App/Application), [SwiftUI](SwiftUIApp/Application) or [tvOS](TVApp/Application). Follow the feature folders from the screen to its grid configuration. All three targets compile the [coffee model](Model/Catalog) and [shop state](Model/Shop). The model also builds as the BeansModel Swift package target on macOS. [Shared](Shared) holds artwork and grid item types for the app targets.

| Feature | Start here |
| --- | --- |
| UIKit app | [MarketTabs](App/Application/MarketTabs.swift) creates three navigation stacks backed by one [ShopStore](App/Shop/ShopStore.swift). |
| Shop, favorites and cart | [MarketController](App/Shop/MarketController.swift) manages search and page requests. Follow [registration](App/Shop/MarketController+Registration.swift) for prefetching and [MarketSections](App/Shop/MarketSections.swift) for layouts, placeholders and empty states. |
| Product views | Shop and Discover use the same [card and row registrations](App/Coffee/PlateaController+Coffee.swift), [product detail](App/Coffee/CoffeeDetail.swift) and [pack artwork](Shared/Coffee/PackArt.swift). |
| Discover | [DiscoverLoader](App/Discover/DiscoverLoader.swift) owns requests and retries. [DiscoverGrid](App/Discover/DiscoverGrid.swift) builds the shelves. [DiscoverController](App/Discover/DiscoverController.swift) tracks impressions. |
| Cinema | [CinemaLayout](App/Cinema/CinemaLayout.swift) configures the rail, film grid and scrolling effects. [FilmCell](App/Cinema/FilmCell.swift) provides the zoom source. |
| SwiftUI catalog | [CoffeeCatalog](SwiftUIApp/Catalog/CoffeeCatalog.swift) owns the screen state and preview. [CatalogGrid](SwiftUIApp/Catalog/CatalogGrid.swift) registers the [hosted row](SwiftUIApp/Catalog/CoffeeRow.swift) and forwards actions. |
| Apple TV | [TVScene](TVApp/Application/TVScene.swift) chooses the [catalog](TVApp/Catalog/TVCatalog.swift) or [Cinema](TVApp/Cinema/TVCinema.swift). Both support remote focus. |

[Model tests](ModelTests/MarketModelTests.swift) run on macOS and iOS. The [UIKit screen tests](Tests) follow the feature folders and share one serialized suite. [TVFocusTests](TVTests/TVFocusTests.swift) check selection after an insertion. See [automated journeys](Testing.md#automated-journeys) for end-to-end checks.

The coffee shop uses standard cells. Cinema supplies a custom cell that exposes its artwork to the transition provider. The grid uses one noninteractive system button as the content of each standard cell. Selection goes through the collection view. List rows use the system content configuration. The cart attaches a `UIStepper` as an accessory.

The sample uses [system text styles](https://developer.apple.com/design/human-interface-guidelines/typography), [tab bars](https://developer.apple.com/design/human-interface-guidelines/tab-bars) and [search fields](https://developer.apple.com/design/human-interface-guidelines/search-fields). Use the [device checklist](../../Documentation/Platforms.md#before-releasing-an-app) to verify accessibility in your own app.
