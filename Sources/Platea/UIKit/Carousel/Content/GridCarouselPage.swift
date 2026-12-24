// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

#if canImport(UIKit) && !os(tvOS)
    import UIKit

    /// A carousel page receives focus only when it is visible, centered and at rest.
    @MainActor
    open class GridCarouselPage: UICollectionViewCell {
        weak var carousel: GridCarouselCell?

        /// Called once per focus transition. Stop media when focus is lost.
        open func focusDidChange(_ focused: Bool) {}

        /// Pause the timer while playing a preview.
        public func pauseAutoAdvance() {
            guard let carousel, carousel.focusedPage === self else { return }
            carousel.pauseTimer()
        }

        /// Advance only when this page owns focus and another page exists.
        public func advance() {
            guard let carousel, carousel.focusedPage === self else { return }
            carousel.advance()
        }
    }
#endif
