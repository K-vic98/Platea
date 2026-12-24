// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

#if canImport(UIKit)
    import Platea

    @MainActor
    final class FocusPage: GridCarouselPage {
        var ownsFocus = false
        var pauseOnFocus = false
        override func focusDidChange(_ value: Bool) {
            super.focusDidChange(value)
            ownsFocus = value
            if value && pauseOnFocus { pauseAutoAdvance() }
        }
    }
#endif
