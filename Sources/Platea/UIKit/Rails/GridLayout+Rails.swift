// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

#if canImport(UIKit)
    extension GridLayout {
        var centered: Bool {
            if case .rail(_, _, .groupPagingCentered) = self { return true }
            return false
        }
    }
#endif
