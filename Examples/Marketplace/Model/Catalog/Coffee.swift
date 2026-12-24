// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

struct Coffee: Equatable, Identifiable, Sendable {
    let id: Int
    let name: String
    let notes: String
    let brew: Selection
    var price: Int  // USD cents
    let roaster: String
    let berry: Bool

    var previousPrice: Int?
}
