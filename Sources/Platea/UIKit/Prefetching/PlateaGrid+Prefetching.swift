// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

#if canImport(UIKit)
    import UIKit

    extension PlateaGrid {
        /// Cancel all outstanding hints. The registered handlers remain available.
        public func cancelPrefetching() {
            gridView.prefetcher.cancelAll()
            gridView.hints.cancelAll()
        }

        /// Observe one section near its end. Zero remaining means its last item.
        ///
        /// The default allows prefetch to trigger a hint before the last item appears.
        /// Use `.display` to wait for display. Both modes coalesce hints and leave the UIKit
        /// callback before calling the handler. Looping grids never emit continuation hints.
        /// The client gates repeated requests across turns. Pass nil to remove the handler.
        public func onNearEnd(
            of sectionID: String, within remaining: Int = 0,
            trigger: GridPaginationTrigger = .prefetchAndDisplay,
            perform: (@MainActor (GridPrefetchContext) -> Void)?
        ) {
            gridView.hints.observe(sectionID, within: remaining, trigger: trigger, perform: perform)
        }

        /// Warm an app cache independently of pagination. Cells must work without prefetching.
        /// Replacing the handler or passing nil cancels outstanding hints for this model type.
        public func prefetch<Model: GridItemModel>(
            _ type: Model.Type,
            perform: (@MainActor (GridPrefetchContext, Model) async -> Void)?
        ) {
            let key = ObjectIdentifier(type)
            guard let perform else {
                gridView.prefetcher.register(key, load: nil)
                return
            }
            gridView.prefetcher.register(key) { context, model in
                guard let item = model as? Model else { return }
                await perform(context, item)
            }
        }
    }
#endif
