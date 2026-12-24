// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

#if canImport(UIKit)
    import UIKit

    /// Common operations for an embedded ``PlateaGridView`` and a full-screen ``PlateaController``.
    /// Use `any PlateaGrid` to configure either one with the same code.
    @MainActor
    public protocol PlateaGrid: AnyObject {
        /// The grid that owns the collection, registrations and current snapshot.
        var gridView: PlateaGridView { get }
    }

    extension PlateaGrid {
        /// Customize appearance and refresh controls here. Keep the delegate and data sources attached.
        public var collectionView: UICollectionView { gridView.managedCollectionView }

        /// Further restrict keyboard and remote focus when the collection allows it.
        /// This does not change VoiceOver reading order or disable touch activation.
        public var canFocusItem: (@MainActor (_ sectionID: String, _ slotID: String) -> Bool)? {
            get { gridView.configuration.canFocusItem }
            set { gridView.configuration.canFocusItem = newValue }
        }

        /// Called synchronously before display, never by prefetch alone. May repeat.
        /// For a finite section, zero remaining means its last placement. Looping grids report physical copies.
        /// A render submitted here is validated immediately and applied after the callback.
        /// The client owns request deduplication.
        public var willDisplayItem: (@MainActor (_ sectionID: String, _ slotID: String, _ remaining: Int) -> Void)? {
            get { gridView.configuration.willDisplayItem }
            set { gridView.configuration.willDisplayItem = newValue }
        }
    }
#endif
