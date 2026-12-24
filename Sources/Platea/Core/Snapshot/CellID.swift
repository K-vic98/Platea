// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

struct CellID: Hashable, Sendable {
    let section: String
    let slot: String
    let renderer: ObjectIdentifier
    // Each copy needs a distinct diffable ID. Only replica zero owns a model.
    var replica = 0
    var original: Self { Self(section: section, slot: slot, renderer: renderer) }
}
