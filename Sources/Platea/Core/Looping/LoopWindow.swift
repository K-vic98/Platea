// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

import Foundation

/// A fixed number of whole rows. Moving by one period puts every column over
/// an identical item, including when a row crosses the end of the source.
struct LoopWindow: Equatable, Sendable {
    private static let maxLanes = 64
    private static let maxVisibleRows: CGFloat = 1024
    // Leave half the integer range for rounding the period and padding both ends.
    private static let maxCount = Int.max / (2 * maxLanes)
    private static let replicaLimit = 16_384

    let count: Int
    let lanes: Int
    let margin: Int
    let period: Int

    init?(count: Int, lanes: Int, stride: CGFloat, viewport: CGFloat) {
        guard count > 1, count <= Self.maxCount, (1...Self.maxLanes).contains(lanes),
            stride >= 1, stride.isFinite, viewport > 0, viewport.isFinite
        else { return nil }
        let visible = ceil(viewport / stride)
        guard visible <= Self.maxVisibleRows else { return nil }

        // After count / gcd rows, the first item returns to the first column.
        var gcd = count
        var remainder = lanes
        while remainder != 0 { (gcd, remainder) = (remainder, gcd % remainder) }
        let alignedRows = count / gcd
        margin = Int(visible) + 2
        let repeats = (margin * 2 + alignedRows - 1) / alignedRows
        period = repeats * alignedRows
        self.lanes = lanes
        self.count = count
        // A partial period would shift the columns at the seam. Use a single pass instead.
        guard capacity - count <= Self.replicaLimit else { return nil }
    }

    var capacity: Int { (period + 4 * margin) * lanes }

    func logicalIndex(_ position: Int) -> Int {
        let remainder = position % count
        return remainder < 0 ? remainder + count : remainder
    }

    /// Add this adjustment in points to preserve the fractional offset within a row or card.
    /// Only bidirectional rails wrap at the leading edge. Forward rails and vertical grids
    /// keep the start reachable. The stride includes the gap between rows or cards.
    func shift(at offset: CGFloat, stride: CGFloat, bidirectional: Bool) -> CGFloat {
        let trailing = CGFloat(period + margin) * stride
        guard offset.isFinite, stride >= 1, trailing.isFinite else { return 0 }
        let distance = CGFloat(period) * stride
        if offset >= trailing { return -distance }
        // Rounding below the leading edge would immediately trigger a shift in the opposite direction.
        if bidirectional, offset < CGFloat(margin) * stride, offset + distance < trailing { return distance }
        return 0
    }
}
