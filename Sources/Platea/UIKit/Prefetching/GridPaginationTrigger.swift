// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

#if canImport(UIKit)
    /// Which UIKit events may signal that a finite section is near its end.
    public enum GridPaginationTrigger: Equatable, Sendable {
        /// Trigger only when a qualifying card is about to be displayed.
        case display
        /// Allow speculative prefetch and fall back to display.
        case prefetchAndDisplay
    }
#endif
