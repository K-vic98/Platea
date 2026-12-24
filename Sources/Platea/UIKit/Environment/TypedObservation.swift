// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

#if canImport(UIKit)
    import UIKit

    #if compiler(>=6.2)
        @available(iOS 26, tvOS 26, macCatalyst 26, visionOS 26, *)
        struct TypedObservation: GridObservation {
            let tokens: [NotificationCenter.ObservationToken]
        }
    #endif
#endif
