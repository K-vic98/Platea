// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

#if canImport(UIKit)
    import UIKit

    extension PlateaGrid {
        /// Register each model once. A tap, keyboard activation or remote press delivers the current model.
        /// Moving focus alone never calls `onSelect`.
        /// The event belongs to the active snapshot, even when the app has submitted a newer pending one.
        /// - Throws: A duplicate registration error. The original handler stays installed.
        public func register<Model: GridItemModel, Cell: UICollectionViewCell>(
            _ model: Model.Type,
            cell: Cell.Type,
            configure: @escaping @MainActor (Cell, Model) -> Void,
            onSelect: @escaping @MainActor (GridSelection<Model>) -> Void = { _ in }
        ) throws(GridError) {
            let key = ObjectIdentifier(model)
            let grid = gridView
            guard grid.renderers[key] == nil else { throw GridError.alreadyRegistered(String(reflecting: model)) }
            grid.renderers[key] = GridRenderer(configure: configure, onSelect: onSelect)
        }

        /// Submit a complete screen, validating its sections on the main actor.
        /// Use the snapshot overload to prepare the screen on another actor.
        public func render(_ sections: [GridSection], animated: Bool = false) throws(GridError) {
            try render(GridSnapshot(sections), animated: animated)
        }

        /// Submit a validated snapshot. Only the latest valid pending screen is retained.
        /// - Throws: An unregistered model or layout error before changing the current or pending screen.
        public func render(_ plan: GridSnapshot, animated: Bool = false) throws(GridError) {
            let grid = gridView
            try grid.submit(plan, animated: animated)
            grid.host?.loadViewIfNeeded()
        }
    }
#endif
