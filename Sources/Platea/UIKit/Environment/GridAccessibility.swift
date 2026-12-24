// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

#if canImport(UIKit)
    struct GridAccessibility: Equatable, Sendable {
        var voiceOver = false
        var switchControl = false
        var reduceMotion = false

        var requiresFiniteContent: Bool { voiceOver || switchControl }
    }
#endif
