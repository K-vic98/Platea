# ``PlateaSwiftUI``

Embed a UIKit collection in SwiftUI on iOS 16 and tvOS 16 or later.

## Overview

PlateaSwiftUI depends on Platea. Import both modules to build sections
and display them. PlateaPaging is optional. Pass sections to
``PlateaView``. Register UIKit cells and SwiftUI rows together in its
configuration closure. Use the supplied sender for selection and pagination.
For read-only content, call `PlateaView(sections, onError: report) { grid in … }`.
The action type is inferred as `Never`.
Changing display values belong in the models because registration happens once.

Wrap a state change in `withAnimation` to request UIKit diffable animations.
The first render, disabled transactions and Reduce Motion skip animations.
Use ``PlateaView/loading(_:)`` to request an indicator during the first load.
Cards and skeleton items hide it. Supply a custom `loadingIndicator` during configuration.
On iOS, a SwiftUI `refreshable` modifier installs a refresh control when the app
has not provided its own. To customize the control and action, install them with
`grid.onRefresh(using:perform:)` during configuration. Await the operation inside
the handler. Additional pulls are ignored until it returns. The task is cancelled on dismantling. On tvOS, offer a focusable refresh action. The adapter does not install a pull gesture there.

## Topics

### Present a collection

- ``PlateaView``
