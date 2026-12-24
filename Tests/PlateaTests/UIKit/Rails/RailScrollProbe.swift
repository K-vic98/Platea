// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

#if canImport(UIKit)
    import Testing
    import UIKit

    // Intercept the request before UIKit can raise an exception for an invalid index path.
    final class RailScrollProbe: UICollectionView {
        var counts: [Int] = []
        var requests: [IndexPath] = []
        override var indexPathsForVisibleItems: [IndexPath] { [.init(item: 0, section: 0)] }
        override var numberOfSections: Int { counts.count }
        override func numberOfItems(inSection section: Int) -> Int {
            guard counts.indices.contains(section) else {
                Issue.record("Queried a section before it was available")
                return 0
            }
            return counts[section]
        }
        override func scrollToItem(at indexPath: IndexPath, at position: ScrollPosition, animated: Bool) {
            requests.append(indexPath)
            contentOffset.y += 40
        }
    }
#endif
