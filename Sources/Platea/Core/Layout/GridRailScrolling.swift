// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

/// Native orthogonal scrolling for a horizontal section. Each built-in rail group contains one card.
public enum GridRailScrolling: Equatable, Sendable {
    /// Scroll freely until deceleration ends.
    case continuous
    /// Settle at the leading edge of a group.
    case continuousGroupLeadingBoundary
    /// Move by the visible width of the collection.
    case paging
    /// Move by one group at a time.
    case groupPaging
    /// Center the selected group between its neighbors.
    case groupPagingCentered
}
