// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

import Foundation

/// The spacing between cells and the outer insets of a section, in points.
public struct GridSpacing: Equatable, Sendable {
    /// Default spacing for poster, grid, full-width and rail sections.
    public static let standard = GridSpacing()
    /// Default spacing for system lists and self-sizing sections.
    public static let zero = GridSpacing(horizontalInset: 0, bottomInset: 0, itemGap: 0, rowGap: 0)

    /// Inset on each horizontal edge.
    public let horizontalInset: CGFloat
    /// Space before the first row.
    public let topInset: CGFloat
    /// Space after the last row.
    public let bottomInset: CGFloat
    /// Space between columns or adjacent items in a rail.
    public let itemGap: CGFloat
    /// Space between vertically stacked groups.
    public let rowGap: CGFloat

    /// Each value must be in 0...1,000,000 points. Snapshot construction validates them.
    public init(
        horizontalInset: CGFloat = 16, topInset: CGFloat = 0, bottomInset: CGFloat = 20,
        itemGap: CGFloat = 8, rowGap: CGFloat = 8
    ) {
        self.horizontalInset = horizontalInset
        self.topInset = topInset
        self.bottomInset = bottomInset
        self.itemGap = itemGap
        self.rowGap = rowGap
    }

    /// Width of one equal column, excluding outer insets and all intervening gaps.
    public func columnWidth(in width: CGFloat, columns: Int) -> CGFloat? {
        guard valid, GridGeometry.dimension.contains(width), GridGeometry.columns.contains(columns) else { return nil }
        let available = width - 2 * horizontalInset - CGFloat(columns - 1) * itemGap
        return available > 0 ? available / CGFloat(columns) : nil
    }

    var valid: Bool {
        [horizontalInset, topInset, bottomInset, itemGap, rowGap].allSatisfy(GridGeometry.spacing.contains)
    }
}
