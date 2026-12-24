// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

/// A stable placement of display models sharing a layout.
public struct GridSection: Sendable {
    /// A unique ID across the entire screen, including empty sections.
    public let id: String
    /// The layout applied to all models in the section.
    public let layout: GridLayout
    /// Ordered display values. Mixed model types are supported.
    /// An empty section reserves its ID in the snapshot and displays no content.
    public let items: [any GridItemModel]
    /// The effective spacing, including any client override.
    public let spacing: GridSpacing

    /// Creates a section. Validation occurs when constructing a snapshot.
    public init(id: String, layout: GridLayout, items: [any GridItemModel], spacing: GridSpacing? = nil) {
        self.id = id
        self.layout = layout
        self.items = items
        self.spacing = spacing ?? layout.defaultSpacing
    }
}
