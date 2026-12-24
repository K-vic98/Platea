// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

#if canImport(UIKit)
    import UIKit

    extension GridPaginationHints {
        struct Boundary {
            let remaining: Int
            let trigger: GridPaginationTrigger
            let perform: @MainActor (GridPrefetchContext) -> Void
            var pending: (context: GridPrefetchContext, task: Task<Void, Never>)?
        }
    }
#endif
