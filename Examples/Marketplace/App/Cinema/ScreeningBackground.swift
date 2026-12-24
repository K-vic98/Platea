// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

import UIKit

final class ScreeningBackground: UICollectionReusableView {
    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .secondarySystemBackground
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }
}
