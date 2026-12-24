// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

#if canImport(UIKit)
    import UIKit

    extension PlateaGridView {
        func makeSection(_ id: String, in env: any NSCollectionLayoutEnvironment) -> NSCollectionLayoutSection? {
            guard let section = displayedSection(id) else { return nil }
            guard let layout = section.makeLayout(in: env, layouts: layouts) else { return nil }
            #if os(iOS) && !targetEnvironment(macCatalyst)
                if section.layout.centered {
                    GridRails.alignCenter(layout, insets: GridRails.centerInsets(for: collectionView))
                }
            #endif
            layouts.decorate(layout, id: id)
            if layouts.effects[id] == nil {
                guard preservesRailPositions, case .rail = section.layout else { return layout }
            }
            let original = layout.visibleItemsInvalidationHandler
            layout.visibleItemsInvalidationHandler = { [weak self] items, offset, environment in
                guard let self else { return }
                if !isUpdating, preservesRailPositions, let value = current.byID[id], case .rail = value.layout,
                    let index = source?.index(for: id)
                {
                    // UIKit can report the new viewport with the previous offset before layoutSubviews.
                    rails.resize(to: railViewportWidth)
                    rails.record(
                        value, at: index, items: items, offset: offset,
                        width: environment.container.effectiveContentSize.width,
                        rtl: collectionView.effectiveUserInterfaceLayoutDirection == .rightToLeft)
                }
                original?(items, offset, environment)
                layouts.effects[id]?(items, offset, environment, self.environment.accessibility().reduceMotion)
            }
            return layout
        }
    }
#endif
