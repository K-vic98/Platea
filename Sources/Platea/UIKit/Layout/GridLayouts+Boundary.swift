// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

#if canImport(UIKit)
    import UIKit

    extension GridLayouts {
        struct Boundary {
            let sectionID: String
            let item: @MainActor () -> NSCollectionLayoutBoundarySupplementaryItem
            let dequeue: @MainActor (UICollectionView, IndexPath, GridSection) -> UICollectionReusableView
            let update: @MainActor (UICollectionReusableView, GridSection) -> Void
        }
    }
#endif
