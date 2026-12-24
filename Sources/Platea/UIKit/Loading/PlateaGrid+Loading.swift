// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

#if canImport(UIKit)
    import UIKit

    extension PlateaGrid {
        /// Show an indicator only while the app requests loading and the active snapshot has no cards.
        /// Defaults to false. Empty results, placeholders and page boundaries never start a request.
        public var isLoading: Bool {
            get { gridView.loading.requested }
            set {
                gridView.loading.requested = newValue
                gridView.updateLoading()
            }
        }

        /// A dedicated, self-sizing view for initial loading. Nil selects a large system spinner.
        /// Supply an unattached view. Custom animations can follow attachment to the window.
        public var loadingIndicator: UIView? {
            get { gridView.loading.custom }
            set {
                gridView.loading.custom = newValue
                gridView.updateLoading()
            }
        }

        #if !os(tvOS)
            /// Install one pull-to-refresh action. The default control is a system UIRefreshControl.
            ///
            /// Await the actual refresh in the handler. Repeated pulls are ignored until it returns.
            /// Pass nil to remove the handler and cancel its task. Replacing the registration does the same.
            /// A control installed directly by the app stays untouched. An unavailable replacement
            /// leaves the previous registration intact. Capture the screen weakly.
            /// Releasing the controller cancels a hosted refresh, even if you retain the grid.
            public func onRefresh(
                using control: UIRefreshControl? = nil,
                perform action: (@MainActor () async -> Void)?
            ) {
                let grid = gridView
                if action != nil {
                    if let installed = collectionView.refreshControl, installed !== grid.refreshBinding?.control {
                        return
                    }
                    if let control, control.superview != nil, control !== grid.refreshBinding?.control { return }
                }
                grid.refreshBinding?.detach()
                grid.refreshBinding = nil
                guard let action else { return }
                grid.refreshBinding = GridRefresh(
                    in: collectionView, control: control ?? UIRefreshControl(), isHosted: grid.host != nil,
                    action: action)
            }
        #endif
    }
#endif
