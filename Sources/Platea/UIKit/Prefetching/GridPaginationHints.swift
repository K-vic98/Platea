// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

#if canImport(UIKit)
    import UIKit

    /// Coalesces near-end signals by section, independently of speculative item loads.
    @MainActor
    final class GridPaginationHints {
        private var boundaries: [String: Boundary] = [:]

        func observe(
            _ section: String, within remaining: Int, trigger: GridPaginationTrigger,
            perform: (@MainActor (GridPrefetchContext) -> Void)?
        ) {
            boundaries[section]?.pending?.task.cancel()
            boundaries[section] = perform.map { Boundary(remaining: max(0, remaining), trigger: trigger, perform: $0) }
        }

        func acceptsPrefetch(in section: String, remaining: Int) -> Bool {
            guard let boundary = boundaries[section], boundary.trigger == .prefetchAndDisplay else { return false }
            return boundary.pending == nil && remaining <= boundary.remaining
        }

        func offer(_ context: GridPrefetchContext, from current: GridSnapshot, pending: GridSnapshot?) {
            let section = context.sectionID
            guard let boundary = boundaries[section], context.remaining <= boundary.remaining,
                boundary.pending == nil
            else { return }
            // A stale candidate must not take the only slot for this section in a prefetch batch.
            if let pending, !isValid(context, in: pending, from: current) { return }
            // Leave the UIKit callback before the client can submit another snapshot.
            let task = Task { @MainActor [weak self] in
                guard !Task.isCancelled, let self else { return }
                boundaries[section]?.pending = nil
                boundaries[section]?.perform(context)
            }
            boundaries[section]?.pending = (context, task)
        }

        func cancelAll() {
            for id in boundaries.keys { cancelBoundary(id) }
        }

        private func cancelBoundary(_ section: String) {
            boundaries[section]?.pending?.task.cancel()
            boundaries[section]?.pending = nil
        }

        private func isValid(_ hint: GridPrefetchContext, in plan: GridSnapshot, from current: GridSnapshot) -> Bool {
            let id = hint.sectionID
            if case .loopingGrid = plan.byID[id]?.layout { return false }
            guard let before = current.byID[id]?.items, let after = plan.byID[id]?.items,
                before.count == after.count, after.indices.contains(hint.remaining)
            else { return false }
            let index = after.count - hint.remaining - 1
            return after[index].slotID == hint.slotID && before[index].matches(after[index])
        }

        /// A queued render can replace the catalog before an in-flight animation finishes.
        func reconcile(_ plan: GridSnapshot, from current: GridSnapshot) {
            for (id, boundary) in boundaries {
                if let hint = boundary.pending?.context, !isValid(hint, in: plan, from: current) {
                    cancelBoundary(id)
                }
            }
        }
    }
#endif
