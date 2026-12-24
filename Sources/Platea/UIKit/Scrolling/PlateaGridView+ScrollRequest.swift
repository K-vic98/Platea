// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

#if canImport(UIKit)
    import UIKit

    extension PlateaGridView {
        struct ScrollRequest {
            let section: String
            let slot: String?
            let animated: Bool
        }

        @discardableResult
        func scroll(_ request: ScrollRequest) -> Bool {
            let latest = pending?.snapshot ?? current
            guard let position = latest.position(in: request.section, slot: request.slot) else { return false }
            if isUpdating {
                deferredScroll = request
            } else {
                collectionView.layoutIfNeeded()
                let path = IndexPath(item: position.item, section: position.section)
                collectionView.scrollToItem(
                    at: path, at: .top, animated: request.animated && !environment.accessibility().reduceMotion)
            }
            return true
        }
    }
#endif
