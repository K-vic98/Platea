// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

#if canImport(UIKit)
    import UIKit

    extension GridVisibility {
        @MainActor
        struct Viewport {
            private static let alphaThreshold: CGFloat = 0.01
            var bounds: CGRect
            var alpha: CGFloat = 1

            func clipped(from start: UIView, upTo boundary: UIView? = nil, in window: UIWindow) -> Self? {
                var result = self
                var ancestor: UIView? = start
                while let node = ancestor, node !== boundary {
                    result.alpha *= node.alpha
                    guard !node.isHidden, result.alpha > Self.alphaThreshold else { return nil }
                    if node.clipsToBounds {
                        result.bounds = result.bounds.intersection(node.convert(node.bounds, to: window))
                    }
                    ancestor = node.superview
                }
                return result.bounds.isEmpty ? nil : result
            }
        }
    }
#endif
