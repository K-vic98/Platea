// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

import Platea
import UIKit

/// Temporary placements owned by the app. No product can share this renderer.
struct Placeholder: GridItemModel {
    let index: Int
    let size: CGSize
    let list: Bool
    let style: UIUserInterfaceStyle
    var slotID: String { "placeholder-\(index)" }
}

extension Display {
    static func placeholder(_ cell: UICollectionViewCell, _ item: Placeholder) {
        cell.isUserInteractionEnabled = false
        cell.accessibilityIdentifier = item.slotID
        cell.isAccessibilityElement = item.index == 0
        cell.accessibilityLabel = item.index == 0 ? "Loading coffee" : nil
        cell.accessibilityTraits = .staticText

        var background = UIBackgroundConfiguration.clear()
        background.image = UIGraphicsImageRenderer(size: item.size).image { _ in
            UIColor.tertiarySystemFill.resolvedColor(with: cell.traitCollection).setFill()
            func block(_ x: CGFloat, _ y: CGFloat, _ width: CGFloat, _ height: CGFloat, _ radius: CGFloat) {
                let rect = CGRect(x: x, y: y, width: width, height: height)
                UIBezierPath(roundedRect: rect, cornerRadius: radius).fill()
            }
            let width = item.size.width
            if item.list {
                block(0, 6, 64, 72, 10)
                block(80, 19, (width - 80) * 0.62, 14, 6)
                block(80, 45, (width - 80) * 0.42, 12, 6)
            } else {
                let height = min(width, 224)
                let y = max(0, (item.size.height - height - 68) / 2)
                block(0, y, width, height, 12)
                block(width * 0.15, y + height + 10, width * 0.7, 14, 6)
                block(width * 0.25, y + height + 32, width * 0.5, 11, 5)
                block(width * 0.32, y + height + 52, width * 0.36, 15, 6)
            }
        }
        cell.backgroundConfiguration = background
    }
}
