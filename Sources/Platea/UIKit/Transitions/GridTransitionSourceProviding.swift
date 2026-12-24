// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

#if canImport(UIKit)
    import UIKit

    /// A cell may supply artwork or another descendant as its transition source.
    /// Return nil to decline a transition while the artwork is unavailable.
    @MainActor
    public protocol GridTransitionSourceProviding: AnyObject {
        /// The live view for the current placement.
        var gridTransitionSource: UIView? { get }
    }
#endif
