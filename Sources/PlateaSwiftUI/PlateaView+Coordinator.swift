// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

#if canImport(UIKit)
    import Platea
    import SwiftUI
    import UIKit

    extension PlateaView {
        /// Keeps action routing and refresh work alive for the lifetime of the host.
        @MainActor
        public final class Coordinator {
            var send: Send?
            var configurationError: (any Error)?
            private(set) var hasRendered = false
            private var reporting: Task<Void, Never>?
            private var lastFailure: (any Error)?

            #if !os(tvOS)
                private var refresh: RefreshAction?
                private weak var installed: UIRefreshControl?

                func updateRefresh(
                    _ action: RefreshAction?, in grid: PlateaController, dismantling: Bool = false
                ) {
                    refresh = action
                    if action == nil {
                        if dismantling || (installed != nil && grid.collectionView.refreshControl === installed) {
                            grid.onRefresh(perform: nil)
                        }
                        installed = nil
                    } else if grid.collectionView.refreshControl == nil {
                        grid.onRefresh { [weak self] in await self?.refresh?() }
                        installed = grid.collectionView.refreshControl
                    }
                }
            #endif

            func didRender() {
                hasRendered = true
                lastFailure = nil
                reporting?.cancel()
                reporting = nil
            }

            func report(_ error: any Error, onError: @escaping @MainActor (any Error) -> Void) {
                // A later snapshot can fix invalid content, but configuration runs only once per controller.
                if let previous = lastFailure {
                    if configurationError != nil { return }
                    if let failure = error as? GridError, previous as? GridError == failure { return }
                }
                lastFailure = error
                reporting?.cancel()
                reporting = Task { @MainActor [onError] in
                    if !Task.isCancelled { onError(error) }
                }
            }

            func dismantle(_ grid: PlateaController) {
                reporting?.cancel()
                #if !os(tvOS)
                    updateRefresh(nil, in: grid, dismantling: true)
                #endif
                grid.isLoading = false
                send = nil
                grid.cancelPrefetching()
            }
        }
    }
#endif
