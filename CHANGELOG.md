# Changelog

## Unreleased

## 0.1.1

Two badges in the README show which Swift versions and platforms build successfully on the [Swift Package Index](https://swiftpackageindex.com/K-vic98/Platea).

GitHub Actions updates one test report comment on pull requests from this repository. Forks and Dependabot can view the summary in Actions. Package and mutation tests share one Mac and produce separate reports. See the [contributing guide](CONTRIBUTING.md#pull-requests-and-checks) for the required checks and release process.

The library code and public API are unchanged from 0.1.0. No migration is required.

## 0.1.0

Platea’s first release supports Swift 6 and Xcode 16 or later. UIKit and SwiftUI require iOS 16 or tvOS 16. Models, snapshots and paging also work on macOS 13.

### Products

- **Platea** renders lists, grids and horizontal shelves in one collection view. It tracks items across moves, supports custom layouts and preserves scroll positions. Embed `PlateaGridView` or present `PlateaController` as a screen.
- **PlateaSwiftUI** embeds the collection in SwiftUI and hosts SwiftUI cells on UIKit screens.
- **PlateaPaging** manages cursors, refresh and retries independently of the UI. Sections can load independently or appear together.

The [Beans examples](Examples/Marketplace/README.md) demonstrate all three products on iPhone, iPad and Apple TV.

### Moving from a development checkout

Both grid types expose the same `PlateaGrid` API. Continue calling `register` and `render` on either type. Use `controller.collectionView` for scroll settings. If you used the controller as a delegate or prefetch data source, use `controller.gridView` instead.

A retained grid keeps handling selection, prefetch and impressions after its controller is released. Releasing the controller cancels its managed refresh.
