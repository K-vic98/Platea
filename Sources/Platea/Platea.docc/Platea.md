# ``Platea``

Turn ordered Swift values into a UIKit collection view.

## Overview

Map a response or a local fixture into sections. A section ID identifies one block on the screen. A slot identifies one placement inside a block. The same product can appear twice when its placements are distinct.

You can prepare a ``GridSnapshot`` on any actor. It validates structure, skips empty sections and keeps the remaining order. All model values must be safe to send between tasks. Keep images, closures and store references in the app's cell configuration or selection handler.

On iOS and tvOS, add a ``PlateaGridView`` to an existing container or present a ``PlateaController`` as a screen. Both conform to ``PlateaGrid``. Register cells once and submit each update to the same grid. The controller creates its root ``PlateaController/gridView`` on first access.

The grid checks registered types before any change to the collection. Submit the full screen for every update. While an animation is running, a newer valid submission replaces the pending one.

UIKit checks Reduce Motion when applying the snapshot. On Apple TV, use horizontal rails for directional movement. A tap, keyboard activation or remote press triggers the primary action. Moving focus alone leaves the screen in place. The grid remembers a focused placement by identity. Use ``PlateaGrid/canFocusItem`` to keep headings and placeholders out of directional navigation. The client provides text styles, accessible labels and actions.

On touch platforms, `GridCarouselCell` hosts looping `GridCarouselPage` instances. The carousel follows the active window scene and pauses automatic paging for Reduce Motion, VoiceOver and Switch Control. Sequential navigation with VoiceOver or Switch Control exposes each page once. These types are unavailable on tvOS.

## Topics

### Prepare a screen

- ``GridItemModel``
- ``GridItemAdapter``
- ``GridSection``
- ``GridSnapshot``
- ``GridLayout``
- ``GridSpacing``
- ``GridRailScrolling``
- ``GridError``

### Present and update content

- <doc:UpdatingContent>
- ``PlateaGrid``
- ``PlateaGridView``
- ``PlateaController``
- ``GridSelection``
- ``GridPrefetchContext``
- ``GridPaginationTrigger``
- ``GridImpression``

### Customize a native section

- ``GridLayoutContext``
- ``GridBoundary``
- ``GridTransitionSourceProviding``
- ``PlateaGrid/registerLayout(_:make:)``
- ``PlateaGrid/onVisibleItemsChange(in:perform:)``
- ``PlateaGrid/transitionSource(in:slotID:)``
