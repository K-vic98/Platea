// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

#if canImport(UIKit)
    import UIKit

    /// A UIKit display or prefetch hint. The section and model come from the same snapshot.
    public struct GridPrefetchContext: Sendable, Equatable {
        /// ID of the containing section.
        public let sectionID: String
        /// Stable placement within this section.
        public let slotID: String
        /// Number of elements following the item in this section.
        public let remaining: Int
        /// Estimated layout size, or zero when geometry is unavailable.
        public let size: CGSize
    }
#endif
