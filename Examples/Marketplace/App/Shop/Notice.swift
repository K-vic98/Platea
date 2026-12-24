// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

import Platea
import UIKit

struct Notice: GridItemModel {
    enum Action: Equatable { case retry, shop, finish, more }
    let text: String
    let action: Action
    var slotID: String { "notice" }
}

extension Display {
    static func notice(_ cell: UICollectionViewCell, _ item: Notice) {
        var config = item.action == .finish ? UIButton.Configuration.filled() : .plain()
        config.buttonSize = .large
        config.title = item.text
        config.titleLineBreakMode = .byWordWrapping
        show(config, in: cell, label: item.text)
    }
}
