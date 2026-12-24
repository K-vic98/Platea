# Changelog

## Unreleased

- Embed `PlateaGridView` in a UIKit container or present `PlateaController` as a screen. Both expose the same `PlateaGrid` API. The controller creates its root grid on first access.
- **Migration for branch users**. Keep calling `register` and `render` on either type. Use `controller.collectionView` for scroll settings. If you referenced the controller as a UIKit delegate or prefetch data source, use `controller.gridView` instead.
- A grid retained after controller teardown keeps handling selection, prefetch and impressions. Releasing the controller cancels its managed refresh.
- **Platea** renders lists, grids and horizontal shelves in a single UIKit collection view. It tracks items across edits and moves, supports custom layouts and can preserve scroll positions.
- **PlateaSwiftUI** embeds the collection in SwiftUI and lets UIKit screens use SwiftUI cells.
- **PlateaPaging** handles cursors, refresh and retries. Sections can load independently or appear together.
- The [Beans apps](Examples/Marketplace/README.md) demonstrate all three products on iPhone, iPad and Apple TV.
