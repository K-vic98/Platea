// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

#if canImport(UIKit)
    import UIKit

    extension GridSnapshot {
        @MainActor
        func diffable(
            reconfiguring changed: [CellID], loop: LoopWindow?,
            reconfigureReplica: (CellID, CellID) -> Bool
        ) -> NSDiffableDataSourceSnapshot<String, CellID> {
            var snapshot = NSDiffableDataSourceSnapshot<String, CellID>()
            for (section, ids) in zip(sections, slots) {
                snapshot.appendSections([section.id])
                snapshot.appendItems(ids, toSection: section.id)
            }
            var edits = changed
            if let loop, let ids = slots.last {
                var copies: [CellID] = []
                copies.reserveCapacity(loop.capacity - loop.count)
                for index in loop.count..<loop.capacity {
                    let original = ids[loop.logicalIndex(index)]
                    var id = original
                    id.replica = index / loop.count
                    if !changed.isEmpty, reconfigureReplica(original, id) { edits.append(id) }
                    copies.append(id)
                }
                snapshot.appendItems(copies)
            }
            snapshot.reconfigureItems(edits)
            return snapshot
        }
    }
#endif
