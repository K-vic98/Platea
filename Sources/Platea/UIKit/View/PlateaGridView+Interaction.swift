// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

#if canImport(UIKit)
    import UIKit

    extension PlateaGridView {
        /// Combines UIKit focus settings with the client’s placement predicate.
        public func collectionView(_ view: UICollectionView, canFocusItemAt path: IndexPath) -> Bool {
            guard view.isEditing ? view.allowsFocusDuringEditing : view.allowsFocus else { return false }
            guard let canFocusItem else { return true }
            guard let id = source?.itemIdentifier(for: path) else { return false }
            return canFocusItem(id.section, id.slot)
        }

        /// Records the newly focused placement by identity.
        public func collectionView(
            _ view: UICollectionView, didUpdateFocusIn context: UICollectionViewFocusUpdateContext,
            with coordinator: UIFocusAnimationCoordinator
        ) {
            rememberFocus(at: context.nextFocusedIndexPath)
        }

        func rememberFocus(at path: IndexPath?) {
            guard let path, let id = source?.itemIdentifier(for: path) else { return }
            focusedID = id
        }

        /// Resolves the remembered placement in the current snapshot.
        public func indexPathForPreferredFocusedView(in view: UICollectionView) -> IndexPath? {
            guard let focusedID, let path = preferredPath(for: focusedID),
                collectionView(view, canFocusItemAt: path)
            else { return nil }
            return path
        }

        /// Clears the highlight without activating a model.
        public func collectionView(_ view: UICollectionView, didSelectItemAt indexPath: IndexPath) {
            view.deselectItem(at: indexPath, animated: false)
        }

        /// Routes an explicit activation to the current registered model.
        public func collectionView(_ view: UICollectionView, performPrimaryActionForItemAt indexPath: IndexPath) {
            guard let source, let id = source.itemIdentifier(for: indexPath),
                let path = source.indexPath(for: id.original), let model = current.values[id.original],
                current.slots.indices.contains(path.section), current.slots[path.section].indices.contains(path.item),
                current.slots[path.section][path.item] == id.original
            else { return }
            activatedID = id
            renderers[id.renderer]?.select(id, path, model)
        }
    }
#endif
