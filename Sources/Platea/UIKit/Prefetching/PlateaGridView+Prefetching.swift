// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

#if canImport(UIKit)
    import UIKit

    extension PlateaGridView: UICollectionViewDataSourcePrefetching {
        private func isRepeating(_ id: CellID) -> Bool {
            // The first display can precede viewport measurement and physical expansion.
            if case .loopingGrid = current.byID[id.section]?.layout { return true }
            return false
        }

        /// Starts speculative work only for placements with a consumer.
        public func collectionView(_ view: UICollectionView, prefetchItemsAt paths: [IndexPath]) {
            for path in paths {
                guard let id = source?.itemIdentifier(for: path), let model = current.values[id.original] else {
                    continue
                }
                let remaining = view.numberOfItems(inSection: path.section) - path.item - 1
                let offerBoundary = !isRepeating(id) && hints.acceptsPrefetch(in: id.section, remaining: remaining)
                guard offerBoundary || prefetcher.needsPrefetch(id, path: path) else { continue }
                let context = GridPrefetchContext(
                    sectionID: id.section, slotID: id.slot,
                    remaining: remaining,
                    size: view.layoutAttributesForItem(at: path)?.size ?? .zero
                )
                if offerBoundary { hints.offer(context, from: current, pending: pending?.snapshot) }
                prefetcher.prefetch(context, id: id, model: model, path: path)
            }
        }

        /// Cancels speculative jobs at the paths UIKit no longer needs.
        public func collectionView(_ view: UICollectionView, cancelPrefetchingForItemsAt paths: [IndexPath]) {
            prefetcher.cancel(paths)
        }

        /// Suspends a departing carousel, including its timer and focused page.
        public func collectionView(
            _ view: UICollectionView, didEndDisplaying cell: UICollectionViewCell, forItemAt indexPath: IndexPath
        ) {
            #if !os(tvOS)
                (cell as? GridCarouselCell)?.setVisible(false)
            #endif
        }

        /// Supplies display and paging signals for the current placement.
        public func collectionView(
            _ view: UICollectionView, willDisplay cell: UICollectionViewCell, forItemAt indexPath: IndexPath
        ) {
            #if !os(tvOS)
                (cell as? GridCarouselCell)?.setVisible(true)
            #endif
            scheduleRailRestore()
            guard let id = source?.itemIdentifier(for: indexPath) else { return }
            let remaining = view.numberOfItems(inSection: indexPath.section) - indexPath.item - 1
            if !isRepeating(id) {
                hints.offer(
                    .init(sectionID: id.section, slotID: id.slot, remaining: remaining, size: cell.bounds.size),
                    from: current, pending: pending?.snapshot)
            }
            notifyWillDisplay(id, remaining: remaining)
        }
    }
#endif
