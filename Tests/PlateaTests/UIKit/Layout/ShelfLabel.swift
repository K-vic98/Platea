// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

#if canImport(UIKit)
    import UIKit

    final class ShelfLabel: UICollectionReusableView {
        override init(frame: CGRect) {
            super.init(frame: frame)
            heightAnchor.constraint(equalToConstant: 40).isActive = true
        }
        @available(*, unavailable)
        required init?(coder: NSCoder) { fatalError() }
    }
#endif
