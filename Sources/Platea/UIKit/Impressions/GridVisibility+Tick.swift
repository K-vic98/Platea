// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

#if canImport(UIKit)
    import UIKit

    extension GridVisibility {
        // CADisplayLink retains its target. Keep the screen outside that ownership chain.
        final class Tick: NSObject {
            weak var owner: GridVisibility?
            @MainActor @objc func fire(_ clock: CADisplayLink) {
                guard let owner else {
                    clock.invalidate()
                    return
                }
                owner.sample()
            }
        }
    }
#endif
