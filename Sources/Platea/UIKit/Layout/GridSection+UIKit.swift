// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

#if canImport(UIKit)
    import UIKit

    extension GridSection {
        @MainActor
        func makeLayout(in environment: NSCollectionLayoutEnvironment, layouts: GridLayouts = GridLayouts())
            -> NSCollectionLayoutSection?
        {
            let size = environment.container.effectiveContentSize
            let regular = environment.traitCollection.horizontalSizeClass == .regular
            let landscape = size.width > size.height
            let count = layout.columns(regular: regular, landscape: landscape)
            let section: NSCollectionLayoutSection

            func row(width: NSCollectionLayoutDimension, height: CGFloat) -> NSCollectionLayoutSection {
                let item = NSCollectionLayoutItem(
                    layoutSize: .init(
                        widthDimension: .fractionalWidth(1 / CGFloat(count)), heightDimension: .fractionalHeight(1)
                    ))
                let group = NSCollectionLayoutGroup.horizontal(
                    layoutSize: .init(widthDimension: width, heightDimension: .absolute(height)),
                    repeatingSubitem: item, count: count
                )
                group.interItemSpacing = .fixed(spacing.itemGap)
                return NSCollectionLayoutSection(group: group)
            }

            switch layout {
            case .list:
                section = .list(
                    using: UICollectionLayoutListConfiguration(appearance: .plain), layoutEnvironment: environment)
            case .fitted(let h):
                let estimate = NSCollectionLayoutSize(
                    widthDimension: .fractionalWidth(1), heightDimension: .estimated(h))
                let group = NSCollectionLayoutGroup.vertical(
                    layoutSize: estimate, subitems: [.init(layoutSize: estimate)])
                section = NSCollectionLayoutSection(group: group)
            case .posters(_, _, _, let ratio):
                let width = spacing.columnWidth(in: size.width, columns: count) ?? 1
                section = row(width: .fractionalWidth(1), height: min(GridGeometry.maximum, max(1, width / ratio)))
            case .fullWidth(let h), .grid(_, _, let h, _), .loopingGrid(_, let h):
                section = row(width: .fractionalWidth(1), height: h)
            case .custom(let key):
                return layouts.factories[key]?(
                    .init(sectionID: id, itemCount: items.count, spacing: spacing, environment: environment))
            case .rail(let w, let h, let scrolling):
                section = row(width: .absolute(w), height: h)
                section.orthogonalScrollingBehavior = scrolling.behavior
            }
            if case .rail = layout {
                section.interGroupSpacing = spacing.itemGap
            } else {
                section.interGroupSpacing = spacing.rowGap
            }
            section.contentInsets = .init(
                top: spacing.topInset, leading: spacing.horizontalInset,
                bottom: spacing.bottomInset, trailing: spacing.horizontalInset)
            return section
        }
    }
#endif
