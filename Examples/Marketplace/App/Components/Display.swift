// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

import UIKit

@MainActor
enum Display {
    static func show(_ config: UIButton.Configuration, in cell: UICollectionViewCell, label: String) {
        let button: UIButton
        if let existing = cell.contentView.subviews.first as? UIButton {
            button = existing
        } else {
            button = UIButton(frame: cell.contentView.bounds)
            button.autoresizingMask = [.flexibleWidth, .flexibleHeight]
            button.isUserInteractionEnabled = false
            button.isAccessibilityElement = false
            cell.contentView.addSubview(button)
        }
        button.configuration = config
        cell.isAccessibilityElement = true
        cell.accessibilityLabel = label
        cell.accessibilityTraits = .button
        cell.configurationUpdateHandler = { [weak button] _, state in
            button?.isHighlighted = state.isHighlighted
        }
    }
}
