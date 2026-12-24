// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

#if canImport(UIKit)
    import UIKit

    /// Inputs for one pass of a custom compositional layout. Do not retain the environment.
    @MainActor
    public struct GridLayoutContext {
        /// Stable placement of this section in the snapshot.
        public let sectionID: String
        /// Logical number of items in this section.
        public let itemCount: Int
        /// Client spacing. The factory decides which insets and gaps to apply.
        public let spacing: GridSpacing
        /// Current container dimensions, insets and traits.
        public let environment: any NSCollectionLayoutEnvironment
    }
#endif
