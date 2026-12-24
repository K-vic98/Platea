// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

#if canImport(UIKit)
    import UIKit

    extension PlateaGridView {
        var railViewportWidth: CGFloat {
            let insets = collectionView.safeAreaInsets
            return collectionView.bounds.width - insets.left - insets.right
        }

        func scheduleRailRestore() {
            guard !isUpdating else { return }
            rails.scheduleRestore { [weak self] in self?.restoreVisibleRails() }
        }

        func restoreVisibleRails() {
            guard !isUpdating, rails.hasPending else { return }
            collectionView.layoutIfNeeded()
            rails.restore(in: collectionView, plan: current)
        }
    }
#endif
