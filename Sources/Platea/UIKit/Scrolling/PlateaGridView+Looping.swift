// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

#if canImport(UIKit)
    import UIKit

    extension PlateaGridView {
        func loopWindow(for plan: GridSnapshot) -> LoopWindow? {
            #if os(tvOS)
                return nil
            #else
                guard let last = plan.sections.last, case .loopingGrid(let columns, let height) = last.layout,
                    !environment.accessibility().requiresFiniteContent
                else { return nil }
                return LoopWindow(
                    count: last.items.count, lanes: columns, stride: height + last.spacing.rowGap,
                    viewport: collectionView.bounds.height)
            #endif
        }

        /// Rebase the final grid by whole periods, preserving the fractional row offset.
        public func scrollViewDidScroll(_ scrollView: UIScrollView) {
            guard !isUpdating, !recentering, let loop,
                let last = current.sections.last, case .loopingGrid(_, let height) = last.layout
            else { return }
            let stride = height + last.spacing.rowGap
            let offset = scrollView.contentOffset.y
            guard offset >= CGFloat(loop.period + loop.margin) * stride,
                let first = collectionView.layoutAttributesForItem(
                    at: IndexPath(item: 0, section: current.sections.count - 1))
            else { return }
            let change = loop.shift(at: offset - first.frame.minY, stride: stride, bidirectional: false)
            guard change != 0 else { return }
            recentering = true
            scrollView.bounds.origin.y += change
            recentering = false
        }
    }
#endif
