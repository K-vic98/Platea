// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

#if canImport(UIKit)
    /// The owner retains one observation per subscription. Handlers capture the owner weakly.
    protocol GridObservation {}
#endif
