// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

/// A placement that met both the visible-area and continuous-time thresholds.
/// The client decides what to count and where to send it.
public struct GridImpression: Equatable, Sendable {
    /// ID of the section containing the placement.
    public let sectionID: String
    /// The placement ID within the section.
    public let slotID: String
    /// Visible area divided by the full cell area at the qualifying sample.
    public let visibleFraction: Double
    /// Elapsed time since the first consecutive qualifying sample.
    public let duration: Duration
}
