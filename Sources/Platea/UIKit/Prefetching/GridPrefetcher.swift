// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

#if canImport(UIKit)
    import UIKit

    /// Owns speculative work independently of the data source and the shared page request.
    @MainActor
    final class GridPrefetcher {
        typealias Handler = @MainActor (GridPrefetchContext, any GridItemModel) async -> Void
        private var loaders: [ObjectIdentifier: Handler] = [:]
        private var jobs: [IndexPath: PrefetchJob] = [:]

        func register(_ key: ObjectIdentifier, load: Handler?) {
            for (path, job) in jobs where job.id.renderer == key { jobs[path] = nil }
            loaders[key] = load
        }

        func needsPrefetch(_ id: CellID, path: IndexPath) -> Bool {
            jobs[path] == nil && loaders[id.renderer] != nil
        }

        func prefetch(_ context: GridPrefetchContext, id: CellID, model: any GridItemModel, path: IndexPath) {
            guard jobs[path] == nil, let load = loaders[id.renderer] else { return }
            let token = UUID()
            let task = Task { @MainActor [weak self] in
                guard !Task.isCancelled else { return }
                await load(context, model)
                // A cancelled loader may finish after another job has taken its path.
                guard let self, jobs[path]?.token == token else { return }
                jobs[path] = nil
            }
            jobs[path] = PrefetchJob(id: id, token: token, task: task)
        }

        func cancel(_ paths: [IndexPath]) {
            for path in paths { jobs[path] = nil }
        }

        func cancelAll() {
            jobs.removeAll()
        }

        /// UIKit cancels by index path. Discard a hint if that path now represents another item.
        func reconcile(_ plan: GridSnapshot, from current: GridSnapshot, changed: Set<CellID>) {
            for (path, job) in jobs {
                guard plan.slots.indices.contains(path.section),
                    plan.slots[path.section].indices.contains(path.item),
                    plan.slots[path.section][path.item] == job.id,
                    !changed.contains(job.id),
                    !plan.changedLayout(for: job.id.section, from: current)
                else {
                    jobs[path] = nil
                    continue
                }
            }
        }
    }
#endif
