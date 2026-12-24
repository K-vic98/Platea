# Platforms and accessibility

Platea owns the collection, layout and update lifecycle. Each app owns the meaning and presentation of its content. A single section model works across platforms when the client chooses an appropriate layout and interaction.

## Platform coverage

| Destination | Minimum | Scope |
| --- | --- | --- |
| iOS and iPadOS | 16 | UIKit and SwiftUI, touch carousel, pull-to-refresh, hosted tests on iPhone |
| tvOS | 16 | UIKit and SwiftUI, native directional focus and horizontal rails, hosted and remote tests on Apple TV |
| Mac Catalyst | 16 | UIKit and SwiftUI package build. Keyboard, pointer and window behavior still need a sample and runtime checks. |
| visionOS | 1 | UIKit and SwiftUI package build. Spatial interaction and legibility still need runtime checks. |
| macOS | 13 | Models, validation, layout arithmetic, paging, loading policy and the CLI |

The three products share a Swift 6 package. The examples have separate app targets. See [running the checks](../CONTRIBUTING.md#work-locally) for toolchain and simulator requirements.

## Scenes and concurrency

Apps linking the 27 SDK need a [scene-based lifecycle](https://developer.apple.com/documentation/uikit/transitioning-to-the-uikit-scene-based-life-cycle). Both UIKit apps attach a window to the connecting scene. The SwiftUI app uses a window group. A library does not install an application delegate or choose another window for a client. The carousel and impression observer check their own window scene. Suspend impression tracking explicitly while an app overlay obscures content.

Build a `GridSnapshot` on any actor from `Sendable` values. Register cells and apply updates on `MainActor`. Prefetch callbacks run there too. Schedule expensive image work in a client service and cancel obsolete work. The sample draws small local fixtures.

`SectionLoadingPolicy.load` uses structured child tasks with a concurrency limit. The `@Sendable` fetch closure may use an actor-backed client. Updates run serially on the caller's actor, including a custom actor. An async function alone makes no guarantee about what thread runs synchronous work. Keep synchronous decoding and expensive transformations out of UI callbacks. See [loading sections](../Sources/PlateaPaging/PlateaPaging.docc/LoadingSections.md).

## UIKit notifications

[GridEnvironment](../Sources/Platea/UIKit/Environment/GridEnvironment.swift) observes UIKit events on the main actor. With Swift 6.2 or newer and the 26 SDKs or later, it uses [typed UIKit messages](https://developer.apple.com/videos/play/wwdc2025/243/?time=1238) on supported systems. Older systems use selectors with the same synchronous contract. Both paths use the same scene filter and re-read accessibility settings when UIKit reports a change.

| Event | Handling |
| --- | --- |
| Scene will deactivate | Stop the carousel timer, release page focus and interrupt the impression interval before returning to UIKit. Check the view’s current window scene on every event. |
| Scene did activate | Recheck visibility, layout and the client’s pause state before resuming sampling or page focus. |
| VoiceOver or Switch Control changed | Use one finite copy of the content when either setting is enabled. Resolve reading position by logical identity. |
| Reduce Motion changed | Pause automatic paging. When motion is allowed again, resume only an eligible timer. A preview that paused the timer keeps control until focus changes or the page advances. |

[Foundation distinguishes synchronous and asynchronous delivery](https://github.com/swiftlang/swift-foundation/blob/main/Proposals/0011-concurrency-safe-notifications.md). A consumer of an asynchronous sequence can resume after the next UI operation. See the [Swift Forums discussion of this ordering issue](https://forums.swift.org/t/actors-working-serially-with-notificationcenter-messages/76000). Keep lifecycle callbacks short. Use cancellable tasks for delayed work such as advancing a carousel. Use direct callbacks for card activation and explicit snapshots for app state.

Each observer belongs to its grid view, sampler or configured cell. Handlers capture owners weakly. Reconfiguration replaces observations and reuse drops them. [Environment tests](../Tests/PlateaTests/UIKit/Environment/GridEnvironmentTests.swift) use a private notification center and a real window scene. [Carousel tests](../Tests/PlateaTests/UIKit/Carousel) control the delay and accessibility values locally. The approach follows the [controllable clock pattern](https://github.com/pointfreeco/swift-clocks) using Swift's built-in concurrency primitives.

## Design responsibilities

| Concern | Platea | Client |
| --- | --- | --- |
| [Typography](https://developer.apple.com/design/human-interface-guidelines/typography) | Offers self-sizing rows and list layouts. Rebuilds the layout when the policy changes. | Choose semantic system styles, or scale custom fonts with `UIFontMetrics`. Enable multiline text and Dynamic Type. Remeasure fixed heights or switch to a list at accessibility sizes. |
| [Accessibility](https://developer.apple.com/design/human-interface-guidelines/accessibility) | Keeps stable placements and routes actions to the current model. | Supply localized names, values, roles and actions. Hide decorative images. Preserve access to independent controls such as quantity steppers. Check contrast and right-to-left layouts. |
| Motion | Respects Reduce Motion for diffs and programmatic scrolling. The touch carousel cancels its timer for Reduce Motion, VoiceOver and Switch Control. With VoiceOver or Switch Control, it presents one copy of each logical page. | Respect the same preferences in custom cell animations, transitions, previews and loading indicators. Provide manual controls for moving content. |
| [Keyboard and remote focus](https://developer.apple.com/design/human-interface-guidelines/focus-and-selection) | Resolves the preferred focused placement by section, slot and renderer after edits. Falls back to UIKit when it disappears. | Keep slot IDs stable. Use `canFocusItem` to skip headings and placeholders. Provide a visible focus treatment, keep headings readable to VoiceOver and offer explicit actions. |
| Loading | Delivers incremental or grouped updates to the client. | Choose appropriate feedback. A skeleton can expose one loading label. Never give a decorative placeholder a purchase action. Provide a focusable retry on failure. |

A focus predicate controls directional navigation. Configure accessibility elements and selection handlers separately. Use native rails on TV. The touch carousel and the refresh-control bridge are omitted on tvOS.

## Native keyboard behavior

The collection delegate consults `allowsFocus` or `allowsFocusDuringEditing` before applying the optional `canFocusItem` predicate. UIKit chooses a preferred item when the previous placement disappears. [Primary actions](https://developer.apple.com/documentation/uikit/uicollectionviewdelegate/collectionview(_:performprimaryactionforitemat:)) distinguish an explicit activation from a selection update. This lets clients turn on `selectionFollowsFocus` without navigating on each arrow press. The app supplies keyboard shortcuts, including their titles and scope. The library never intercepts text input.

## What automation covers

The UI test bundles use [Swift Testing with XCUIAutomation](https://developer.apple.com/documentation/xcode/adding-tests-to-your-xcode-project). [System audits](https://developer.apple.com/documentation/accessibility/performing-accessibility-audits-for-your-app) inspect the rendered screen. The default audit runs without an issue filter. The tests also exercise real taps, typed shortcuts, search and remote selection. A passing audit covers the visible elements and the checks supported by that runtime. It cannot certify the full experience with assistive technology.

The [shop matrix](../Examples/Marketplace/Testing.md#automated-journeys) verifies actual grid and list frames in both appearances. A separate [VoiceOver check](../Examples/Marketplace/DeviceUITests/VoiceOverTests.swift) follows the spoken sequence in Cinema and checks that the repeating catalog becomes finite while VoiceOver is active. [Duo automation](../Examples/Marketplace/Testing.md#voiceover-and-iphone-duo) checks display changes while a detail is open. Hosted tests also exercise Reduce Motion through injected settings. The system setting and physical devices still need a manual pass.

## Before releasing an app

1. Change text size while the screen is visible. Check wrapping at the largest accessibility size, Bold Text, rotation and a narrow window.
2. With VoiceOver, move across the shelf, save an item, change quantity, trigger an update and retry a failed request. Check that price changes and actions remain understandable without color.
3. Enable Reduce Motion during a carousel delay. Verify that navigation stays manual. Check the same flow with Switch Control and with the app backgrounded.
4. With the TV remote, cross several rails, insert an item before the focused card and return from details. Verify focus after deletion and a failed reload.
5. Run Accessibility Inspector on the actual screen. Verify contrast in both appearances, Large Content Viewer, content in right-to-left languages and understandable reading order.

The [UIKit shop](../Examples/Marketplace/App/Shop/MarketController.swift), [SwiftUI row](../Examples/Marketplace/SwiftUIApp/Catalog/CoffeeRow.swift) and [Apple TV catalog](../Examples/Marketplace/TVApp/Catalog/TVCatalog.swift) demonstrate different client choices. Hosted tests cover only part of this checklist.
