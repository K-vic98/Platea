# Test the Beans examples

Start with the [project setup](README.md#run). Run the hosted screen tests on an iPhone simulator. The UI tests also drive taps, typing, scrolling and remote actions.

## Automated journeys

The app targets iOS 16+ and uses Swift 6. The hosted Swift Testing target requires iOS 17+. Substitute your installed simulator and run this command from `Examples/Marketplace`.

```sh
xcodebuild -project Marketplace.xcodeproj -scheme Marketplace \
  -destination 'platform=iOS Simulator,name=iPhone 16,OS=18.6' \
  -only-testing:MarketplaceTests/ShopScreenTests -parallel-testing-enabled NO test
```

From the package root, choose one portrait iPhone simulator with standard text size and VoiceOver off. The examples use local fixtures. Use Xcode 27.3 for UI automation. From the package root, generate the Xcode project and choose one suite.

```sh
cd Examples/Marketplace
xcodegen generate --spec project.yml
xcodebuild -project Marketplace.xcodeproj -scheme Marketplace \
  -destination 'platform=iOS Simulator,name=iPhone 17,OS=27.3' \
  -only-testing:MarketplaceUITests -parallel-testing-enabled NO test
xcodebuild -project Marketplace.xcodeproj -scheme BeansSwiftUI \
  -destination 'platform=iOS Simulator,name=iPhone 17,OS=27.3' \
  -only-testing:CatalogUITests -parallel-testing-enabled NO test
```

| Screen | What the check verifies |
| --- | --- |
| [Shop](UITests/CollectionJourneyTests.swift) | Four combinations of light and dark appearance with standard and accessibility text. The check samples the rendered background, reads product labels and compares cell frames. |
| Shop update | Swap two cards, replace one, announce the new and previous prices, open the inserted product and undo the update. |
| Shop retry | Switch to a filtered list, simulate an offline request, retry and verify both the filter and the row layout. |
| Discover | Drag two shelves, insert a coffee, fail Espresso, retry and remove the insertion. Check the leading coffee on both shelves after each change. |
| Repeat catalog | Filter to four coffees, enable repetition, scroll past the last row, open a repeated coffee and return to the same vertical position. |
| [Cinema and checkout](UITests/MarketAccessibilityTests.swift) | Swipe, open and return to a centered film, open a short film, use keyboard shortcuts, save a favorite, add to the cart and run system accessibility audits. |
| [SwiftUI catalog](CatalogUITests/CatalogAccessibilityTests.swift) | Audit a hosted row and guide. Search for a missing coffee, correct the query, open the result and dismiss it without losing the query. |

The shop uses a Debug-only window override for appearance. Other apps keep their current settings. Xcode counts the four combinations as one test. Expand the test in Xcode's report navigator to inspect each argument pair, screenshot and interaction log.

## VoiceOver and iPhone Duo

Use Xcode 27.3 (27C47) and run these commands separately. Both generate the [device project](devices.yml) and select just the requested suite. The default [project](project.yml) excludes the device tests. An unsupported destination fails the requested check. These tests do not raise the deployment target of any library product.

```sh
cd Examples/Marketplace
xcodegen generate --spec devices.yml
xcodebuild -project Marketplace.xcodeproj -scheme DeviceChecks \
  -destination 'platform=iOS Simulator,name=iPhone 18 Pro,OS=27.3' \
  -only-testing:DeviceUITests/VoiceOverTests -parallel-testing-enabled NO test
xcodebuild -project Marketplace.xcodeproj -scheme DeviceChecks \
  -destination 'platform=iOS Simulator,name=iPhone Duo,OS=27.3' \
  -only-testing:DeviceUITests/DuoTests -parallel-testing-enabled NO test
```

[VoiceOver](DeviceUITests/VoiceOverTests.swift) reads the titles and origins of two films and moves back to the first one. A second check turns on VoiceOver while the Decaf catalog is repeating, verifies that each coffee has a single accessible instance, then turns it off and checks that repetition resumes. Start with VoiceOver off. The tests restore its initial state and inspect the speech text returned by the service. Listening to pronunciation and exploring the screen by touch remain manual checks.

[Duo](DeviceUITests/DuoTests.swift) restores the second movie on the cover display via `restoreRailPositions`, opens it, unfolds in detail, returns and folds again. A Debug-only launch setting seeds the saved film ID. The regular Cinema test covers the swipe separately. The Duo test checks the actual detail width, the change from two columns to three and back, and the centered poster relative to the short-film row. The side toolbar can shift the usable center away from the screen midpoint. The test restores the initial hinge angle and orientation. Use a simulator with the iOS 27.3 runtime. The 27.2 Duo runtime reports unsupported hinge operations. Open the resulting test report in Xcode to see screenshots.

For a smaller regression check, [Cinema](Tests/Cinema/CinemaLayoutTests.swift) and [the grid](../../Tests/PlateaTests/UIKit/Rails/GridRails+CenteringTests.swift) exercise resizing inside a hosted window in the ordinary iOS tests. They check card identity and live geometry without requiring a hinge.

## Apple TV

[Apple TV remote tests](TVUITests/TVRemoteTests.swift)

The app requires tvOS 16+. The hosted Swift Testing target requires tvOS 17+. From the package root, choose an installed TV destination and run the test separately from the phone tests.

```sh
cd Examples/Marketplace
xcodegen generate --spec project.yml
xcodebuild -project Marketplace.xcodeproj -scheme BeansTV \
  -destination 'platform=tvOS Simulator,name=Apple TV 4K (4th generation) (at 1080p),OS=27.3' \
  -only-testing:BeansTVTests -only-testing:BeansTVUITests -parallel-testing-enabled NO test
```
