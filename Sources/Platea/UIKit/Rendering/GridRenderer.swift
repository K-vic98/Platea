// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

#if canImport(UIKit)
    import UIKit

    /// Erases a typed registration once, keeping cell configuration and activation paired.
    @MainActor
    struct GridRenderer {
        let dequeue: @MainActor (UICollectionView, IndexPath, any GridItemModel) -> UICollectionViewCell?
        let select: @MainActor (CellID, IndexPath, any GridItemModel) -> Void

        init<Model: GridItemModel, Cell: UICollectionViewCell>(
            configure: @escaping @MainActor (Cell, Model) -> Void,
            onSelect: @escaping @MainActor (GridSelection<Model>) -> Void
        ) {
            let registration = UICollectionView.CellRegistration<Cell, Model> { cell, _, item in
                configure(cell, item)
            }
            dequeue = { view, path, value in
                guard let item = value as? Model else { return nil }
                return view.dequeueConfiguredReusableCell(using: registration, for: path, item: item)
            }
            select = { @MainActor @Sendable id, path, value in
                guard let item = value as? Model else { return }
                onSelect(
                    .init(
                        sectionID: id.section, slotID: id.slot,
                        sectionIndex: path.section, itemIndex: path.item, model: item))
            }
        }
    }
#endif
