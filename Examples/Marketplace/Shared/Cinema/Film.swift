// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

import Platea

/// Fictional shorts about the landscapes behind the coffee origins in Beans.
struct Film: GridItemModel {
    let slotID: String
    let title: String
    let origin: String
    let minutes: Int
    let synopsis: String
    let palette: [Int]
    let scene: Int

    init(
        _ id: String, _ title: String, _ origin: String, _ minutes: Int, _ story: String, _ scene: Int, _ colors: [Int]
    ) {
        slotID = id
        self.title = title
        self.origin = origin
        self.minutes = minutes
        synopsis = story
        self.scene = scene
        palette = colors
    }
}
