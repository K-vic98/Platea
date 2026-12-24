// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

import Platea

struct Lot: GridItemModel {
    let coffee: Coffee
    var slotID: String { String(coffee.id) }
}
