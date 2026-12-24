// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

import Platea

struct Poster: GridItemModel {
    let slotID: String
    let projectID: Int
    var title: String

    init(_ slot: String, _ id: Int = 42, _ title: String = "First") {
        slotID = slot
        projectID = id
        self.title = title
    }
}
