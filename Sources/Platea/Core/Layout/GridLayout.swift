// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

import Foundation

/// A section's layout policy. All dimensions use points.
/// Built-in sizes and aspect ratios must be in 0.000001...1,000,000.
/// Adaptive grids use 1...1,024 columns. Looping grids have stricter limits.
public enum GridLayout: Equatable, Sendable {
    /// The cell measures its content, starting from the estimate.
    case fitted(estimatedHeight: CGFloat)
    /// Poster width divided by height. Height is recalculated on rotation and clamped to 1...1,000,000 points.
    /// Only regular-width containers wider than their height use the optional landscape column count.
    case posters(compact: Int, regular: Int, landscape: Int? = nil, aspectRatio: CGFloat)
    /// A plain native collection view list.
    case list
    /// One item per row, spanning the available width inside the insets.
    case fullWidth(height: CGFloat)
    /// A horizontal strip with a fixed card size and native scrolling behavior.
    case rail(width: CGFloat, height: CGFloat, scrolling: GridRailScrolling = .continuous)
    /// Resolve a main-actor layout factory by name. A nonempty section requires a nonempty key.
    case custom(String)

    /// Repeat a completed final grid without extending the client's data.
    /// Use 1...64 columns and a row height of at least one point. Scrolling
    /// upward reaches previous sections. Assistive navigation uses a finite list.
    /// If whole rows and viewport padding require more than 16,384 extra placements,
    /// the grid displays every original once. Neither mode emits near-end signals.
    case loopingGrid(columns: Int, height: CGFloat)
    /// A fixed-height grid. The landscape override applies to regular width only.
    case grid(compact: Int, regular: Int, height: CGFloat, landscape: Int? = nil)

    /// Spacing applied when no override is supplied to the section.
    public var defaultSpacing: GridSpacing {
        switch self {
        case .fitted, .list: .zero
        default: .standard
        }
    }

    var valid: Bool {
        switch self {
        case .list: true
        case .custom(let key): !key.isEmpty
        case .posters(let compact, let regular, let landscape, aspectRatio: let dimension),
            .grid(let compact, let regular, height: let dimension, let landscape):
            GridGeometry.columns.contains(compact) && GridGeometry.columns.contains(regular)
                && GridGeometry.columns.contains(landscape ?? regular) && GridGeometry.dimension.contains(dimension)
        case .fitted(let h), .fullWidth(let h): GridGeometry.dimension.contains(h)
        case .rail(let w, let h, _): GridGeometry.dimension.contains(w) && GridGeometry.dimension.contains(h)
        case .loopingGrid(let columns, let height):
            (1...64).contains(columns) && (1...GridGeometry.maximum).contains(height)
        }
    }

    func columns(regular: Bool, landscape: Bool) -> Int {
        switch self {
        case .loopingGrid(let columns, _): columns
        case .grid(let c, let r, _, let l), .posters(let c, let r, let l, _):
            regular ? (landscape ? l ?? r : r) : c
        default: 1
        }
    }

    /// The unrounded width of an item for a given effective collection width.
    ///
    /// Pass the section's spacing and set `landscape` when the effective width exceeds the effective height.
    /// Only grids and posters with `regular` set to `true` use a landscape column override.
    /// A rail returns its fixed card width even when the card is wider than the container.
    ///
    /// Returns `nil` for custom layouts, invalid geometry or spacing, or insufficient space for the columns.
    public func itemWidth(
        in width: CGFloat, regular: Bool, landscape: Bool = false,
        spacing: GridSpacing? = nil
    ) -> CGFloat? {
        let spacing = spacing ?? defaultSpacing
        guard valid, spacing.valid, GridGeometry.dimension.contains(width) else { return nil }
        if case .custom = self { return nil }
        if case .rail(let railWidth, _, _) = self { return railWidth }
        let count = columns(regular: regular, landscape: landscape)
        return spacing.columnWidth(in: width, columns: count)
    }
}
