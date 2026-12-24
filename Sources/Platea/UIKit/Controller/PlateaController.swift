// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

#if canImport(UIKit)
    import UIKit

    /// A full-screen grid that follows UIKit appearance transitions.
    /// Use ``PlateaGridView`` directly when another controller owns the screen.
    @MainActor
    public final class PlateaController: UIViewController, PlateaGrid {
        private(set) var hostedGrid: PlateaGridView?
        private(set) var hasAppeared = false

        /// The root grid, created on first access. Accessing it does not load the controller's view.
        public var gridView: PlateaGridView {
            if let hostedGrid { return hostedGrid }
            let grid = PlateaGridView()
            grid.host = self
            hostedGrid = grid
            return grid
        }

        /// Creates a controller with no registrations.
        public init() {
            super.init(nibName: nil, bundle: nil)
        }

        @available(*, unavailable)
        required init?(coder: NSCoder) { fatalError() }

        deinit {
            guard let hostedGrid else { return }
            Task { @MainActor [weak hostedGrid] in
                hostedGrid?.didReleaseHost()
            }
        }

        /// Install the grid as the root view.
        public override func loadView() { view = gridView }

        /// Begin sampling after the appearance transition finishes.
        public override func viewDidAppear(_ animated: Bool) {
            super.viewDidAppear(animated)
            hasAppeared = true
            gridView.updateVisibility()
        }

        /// Stop sampling even if the grid remains in its window during a transition.
        public override func viewWillDisappear(_ animated: Bool) {
            super.viewWillDisappear(animated)
            hasAppeared = false
            gridView.updateVisibility()
        }

        /// Cancel speculative work when the screen disappears.
        public override func viewDidDisappear(_ animated: Bool) {
            super.viewDidDisappear(animated)
            gridView.cancelPrefetching()
        }
    }
#endif
