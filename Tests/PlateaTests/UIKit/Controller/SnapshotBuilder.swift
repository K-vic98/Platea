// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

#if canImport(UIKit)
    import Platea

    actor SnapshotBuilder {
        func build(_ sections: [GridSection]) throws -> GridSnapshot {
            try GridSnapshot(sections)
        }
    }
#endif
