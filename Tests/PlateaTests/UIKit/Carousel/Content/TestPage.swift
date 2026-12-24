// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

#if canImport(UIKit)
    import Platea

    final class TestPage: GridCarouselPage {
        var focus: [Bool] = []
        override func focusDidChange(_ focused: Bool) { focus.append(focused) }
    }
#endif
