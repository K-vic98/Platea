// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

#if canImport(UIKit)
    /// A primary action resolved against the displayed snapshot, excluding queued updates.
    ///
    /// The zero-based indices describe this event only. Use stable IDs to resolve later store changes.
    /// A repeated placement has the same logical index on every lap.
    public struct GridSelection<Model: GridItemModel>: Equatable, Sendable {
        /// Stable section identifier.
        public let sectionID: String
        /// Stable placement within the section.
        public let slotID: String
        /// Index among the snapshot's nonempty sections.
        public let sectionIndex: Int
        /// Logical item index within this section, excluding any physical copies.
        public let itemIndex: Int
        /// The activated model from the same snapshot as the indices.
        public let model: Model
    }
#endif
