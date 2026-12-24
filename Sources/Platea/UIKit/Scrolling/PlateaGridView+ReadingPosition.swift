// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

#if canImport(UIKit)
    import UIKit

    extension PlateaGridView {
        struct ReadingPosition {
            let id: CellID
            let distanceFromTop: CGFloat
        }

        func readingPosition(in next: GridSnapshot) -> ReadingPosition? {
            let view = collectionView
            guard !view.isTracking, !view.isDecelerating,
                view.contentOffset.y > -view.adjustedContentInset.top + 1
            else { return nil }

            for path in view.indexPathsForVisibleItems.sorted() {
                guard let id = source?.itemIdentifier(for: path), next.values[id.original] != nil,
                    let layout = current.byID[id.section]?.layout,
                    let frame = view.layoutAttributesForItem(at: path)?.frame
                else { continue }
                // Orthogonal items live in a different scroll view.
                if case .rail = layout { continue }
                if case .rail = next.byID[id.section]?.layout { continue }
                if case .custom = layout { continue }
                if case .custom = next.byID[id.section]?.layout { continue }
                return ReadingPosition(id: id, distanceFromTop: frame.minY - view.contentOffset.y)
            }
            return nil
        }

        func restore(_ position: ReadingPosition) {
            let view = collectionView
            guard !view.isTracking, !view.isDecelerating,
                let path = preferredPath(for: position.id)
            else { return }
            view.layoutIfNeeded()
            guard let frame = view.layoutAttributesForItem(at: path)?.frame else { return }
            let lower = -view.adjustedContentInset.top
            let upper = max(lower, view.contentSize.height - view.bounds.height + view.adjustedContentInset.bottom)
            let y = min(upper, max(lower, frame.minY - position.distanceFromTop))
            if abs(view.contentOffset.y - y) > 0.5 {
                view.setContentOffset(CGPoint(x: view.contentOffset.x, y: y), animated: false)
                view.layoutIfNeeded()
            }
        }
    }
#endif
