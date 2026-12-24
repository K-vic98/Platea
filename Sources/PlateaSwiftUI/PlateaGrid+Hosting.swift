// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

#if canImport(UIKit)
    import Platea
    import SwiftUI
    import UIKit

    extension PlateaGrid {
        /// Register a SwiftUI row with the same stable identity and selection behavior as a UIKit cell.
        /// Keep persistent state in the model. The hosting view may be recycled at any time.
        /// Route the selection through the current action sender when embedding the grid in SwiftUI.
        public func registerHosting<Model: GridItemModel, Row: View>(
            _ model: Model.Type,
            @ViewBuilder content: @escaping @MainActor (Model) -> Row,
            onSelect: @escaping @MainActor (GridSelection<Model>) -> Void = { _ in }
        ) throws(GridError) {
            try register(
                model, cell: UICollectionViewCell.self,
                configure: { cell, item in
                    cell.contentConfiguration = UIHostingConfiguration {
                        content(item).id(item.slotID)
                    }.margins(.all, 0)
                }, onSelect: onSelect)
        }
    }
#endif
