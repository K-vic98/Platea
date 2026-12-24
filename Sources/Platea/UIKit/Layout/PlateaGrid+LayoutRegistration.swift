// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

#if canImport(UIKit)
    import UIKit

    extension PlateaGrid {
        /// Install a factory for a named custom layout before rendering it. Return a fresh section each time.
        /// UIKit owns the resulting geometry. Register supplementary views through this grid.
        /// The grid retains the factory. Capture the grid or its owner weakly if needed.
        /// - Returns: The custom layout to pass directly to a section on this grid.
        @discardableResult
        public func registerLayout(
            _ key: String, make: @escaping @MainActor (GridLayoutContext) -> NSCollectionLayoutSection
        ) throws(GridError) -> GridLayout {
            guard !key.isEmpty else { throw .invalidLayout(key) }
            guard gridView.layouts.factories[key] == nil else { throw .alreadyRegistered("layout:\(key)") }
            gridView.layouts.factories[key] = make
            return .custom(key)
        }

        /// A synchronous layout callback. Reset optional effects when Reduce Motion is on.
        /// UIKit can ignore changes to attributes if any element has an estimated size.
        /// Avoid starting work, mutating the snapshot or retaining the visible items here.
        public typealias VisibleItemsHandler =
            @MainActor (
                _ items: [any NSCollectionLayoutVisibleItem], _ offset: CGPoint,
                _ environment: any NSCollectionLayoutEnvironment, _ reduceMotion: Bool
            ) -> Void

        /// Observe one section after position tracking and any factory-provided handler. Pass nil to stop.
        /// The handler stays registered while the section is absent. Capture the grid or its owner weakly.
        public func onVisibleItemsChange(in sectionID: String, perform: VisibleItemsHandler?) {
            gridView.layouts.effects[sectionID] = perform
            collectionView.collectionViewLayout.invalidateLayout()
        }

        /// Register one header or footer per section edge before the first render.
        /// Use an absolute or estimated height in the same range as built-in grid dimensions.
        /// Configuration also runs for retained visible views when snapshot contents change.
        /// The grid retains the configuration closure. Capture the grid or its owner weakly if needed.
        public func registerBoundary<View: UICollectionReusableView>(
            _ edge: GridBoundary, in sectionID: String, view: View.Type,
            height: NSCollectionLayoutDimension, pinned: Bool = false,
            configure: @escaping @MainActor (View, GridSection) -> Void
        ) throws(GridError) {
            guard height.isAbsolute || height.isEstimated, GridGeometry.dimension.contains(height.dimension) else {
                throw .invalidLayout(sectionID)
            }
            let kind = edge.kind(sectionID)
            guard gridView.layouts.boundaries[kind] == nil else { throw .alreadyRegistered(kind) }
            let registration = UICollectionView.SupplementaryRegistration<View>(elementKind: kind) { _, _, _ in }
            gridView.layouts.boundaries[kind] = .init(
                sectionID: sectionID,
                item: {
                    let item = NSCollectionLayoutBoundarySupplementaryItem(
                        layoutSize: .init(
                            widthDimension: .fractionalWidth(1), heightDimension: height),
                        elementKind: kind, alignment: edge == .header ? .top : .bottom)
                    item.pinToVisibleBounds = pinned
                    return item
                },
                dequeue: { view, path, section in
                    let result = view.dequeueConfiguredReusableSupplementary(using: registration, for: path)
                    configure(result, section)
                    return result
                },
                update: { view, section in
                    if let typed = view as? View { configure(typed, section) }
                })
            collectionView.collectionViewLayout.invalidateLayout()
        }

        /// Install a native background decoration for a section. UIKit creates and reuses the view.
        /// You can register the section ID before its first snapshot.
        public func registerBackground<View: UICollectionReusableView>(
            _ view: View.Type, in sectionID: String
        ) throws(GridError) {
            let kind = "Platea.background:\(sectionID)"
            guard gridView.layouts.backgrounds[sectionID] == nil else { throw .alreadyRegistered(kind) }
            gridView.layouts.backgrounds[sectionID] = kind
            collectionView.collectionViewLayout.register(view, forDecorationViewOfKind: kind)
            collectionView.collectionViewLayout.invalidateLayout()
        }
    }
#endif
