// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

#if canImport(UIKit)
    import UIKit

    @MainActor
    struct GridConfiguration {
        var canFocusItem: (@MainActor (_ sectionID: String, _ slotID: String) -> Bool)?
        var willDisplayItem: (@MainActor (_ sectionID: String, _ slotID: String, _ remaining: Int) -> Void)?
        var preservesReadingPosition = false
        var preservesRailPositions = false
        var isImpressionTrackingPaused = false
    }
#endif
