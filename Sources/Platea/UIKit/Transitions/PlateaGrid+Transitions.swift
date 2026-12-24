// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

#if canImport(UIKit)
    import UIKit

    extension PlateaGrid {
        /// Resolve a live cell by placement. Prefer the activated copy of a looping grid.
        /// Resolve again when returning from detail. A missing or offscreen placement yields nil.
        public func visibleCell(in sectionID: String, slotID: String) -> UICollectionViewCell? {
            collectionView.transitionCell { path in
                guard let id = gridView.source?.itemIdentifier(for: path), id.section == sectionID, id.slot == slotID,
                    gridView.current.values[id.original] != nil
                else { return nil }
                return id == gridView.activatedID
            }
        }

        /// Cells without a provider supply the whole cell. A provider returning nil, an unrelated
        /// view or artwork with no visible area yields nil.
        /// Call from a transition's source provider on both presentation and dismissal.
        public func transitionSource(in sectionID: String, slotID: String) -> UIView? {
            visibleCell(in: sectionID, slotID: slotID)?.resolvedTransitionSource
        }
    }
#endif
