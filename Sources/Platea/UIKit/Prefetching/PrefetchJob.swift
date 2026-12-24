// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

#if canImport(UIKit)
    import Foundation

    final class PrefetchJob {
        let id: CellID
        let token: UUID
        let task: Task<Void, Never>

        init(id: CellID, token: UUID, task: Task<Void, Never>) {
            self.id = id
            self.token = token
            self.task = task
        }

        deinit { task.cancel() }
    }
#endif
