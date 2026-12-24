// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

#if canImport(UIKit)
    import UIKit

    @MainActor
    extension UIView {
        fileprivate var isVisibleForTransition: Bool {
            guard !isHidden, alpha > 0, !bounds.isEmpty else { return false }
            var rect = bounds
            var view: UIView = self
            while let parent = view.superview {
                guard !parent.isHidden, parent.alpha > 0 else { return false }
                rect = view.convert(rect, to: parent)
                if parent.clipsToBounds { rect = rect.intersection(parent.bounds) }
                guard !rect.isEmpty else { return false }
                view = parent
            }
            return true
        }
    }

    @MainActor
    extension UICollectionViewCell {
        var resolvedTransitionSource: UIView? {
            guard let provider = self as? any GridTransitionSourceProviding else { return self }
            guard let source = provider.gridTransitionSource, source.isDescendant(of: self),
                source.isVisibleForTransition
            else { return nil }
            return source
        }
    }

    @MainActor
    extension UICollectionView {
        /// Resolve only live placements. A prefetched but offscreen cell is not a transition target.
        /// A `nil` match skips the cell. A `true` match selects the activated copy immediately.
        /// Among `false` matches, prefer the cell nearest the collection's center.
        func transitionCell(_ match: (IndexPath) -> Bool?) -> UICollectionViewCell? {
            var closest: UICollectionViewCell?
            var distance = CGFloat.infinity
            for cell in visibleCells {
                guard let path = indexPath(for: cell), let preferred = match(path), cell.isVisibleForTransition
                else { continue }
                if preferred { return cell }
                let center = cell.convert(CGPoint(x: cell.bounds.midX, y: cell.bounds.midY), to: self)
                let delta = hypot(center.x - bounds.midX, center.y - bounds.midY)
                if delta < distance {
                    closest = cell
                    distance = delta
                }
            }
            return closest
        }
    }
#endif
