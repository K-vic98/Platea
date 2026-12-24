// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

#if canImport(UIKit)
    import UIKit

    @MainActor
    final class GridLayouts {
        var factories: [String: @MainActor (GridLayoutContext) -> NSCollectionLayoutSection] = [:]
        var effects: [String: PlateaGridView.VisibleItemsHandler] = [:]
        var boundaries: [String: Boundary] = [:]
        var backgrounds: [String: String] = [:]

        func validate(_ plan: GridSnapshot) throws(GridError) {
            for section in plan.sections {
                if case .custom(let key) = section.layout, factories[key] == nil {
                    throw .unregistered("layout:\(key)")
                }
            }
        }

        func decorate(_ layout: NSCollectionLayoutSection, id: String) {
            guard !boundaries.isEmpty || !backgrounds.isEmpty else { return }
            for edge in [GridBoundary.header, .footer] {
                if let boundary = boundaries[edge.kind(id)] {
                    layout.boundarySupplementaryItems.append(boundary.item())
                }
            }
            if let kind = backgrounds[id] {
                layout.decorationItems.append(.background(elementKind: kind))
            }
        }

        func refreshBoundaries(in view: UICollectionView, plan: GridSnapshot) {
            for (kind, boundary) in boundaries {
                guard let section = plan.byID[boundary.sectionID] else { continue }
                for displayed in view.visibleSupplementaryViews(ofKind: kind) {
                    boundary.update(displayed, section)
                }
            }
        }
    }
#endif
