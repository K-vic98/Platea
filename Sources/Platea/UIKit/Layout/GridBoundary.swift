// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

#if canImport(UIKit)
    /// The edge to which a section's supplementary view belongs.
    public enum GridBoundary: Sendable {
        /// Before the first group.
        case header
        /// After the last group.
        case footer

        func kind(_ section: String) -> String {
            self == .header ? "Platea.header:\(section)" : "Platea.footer:\(section)"
        }
    }
#endif
