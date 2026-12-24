// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

import Foundation

enum GridGeometry {
    static let maximum: CGFloat = 1_000_000
    static let dimension = (1 / maximum)...maximum
    static let spacing = CGFloat.zero...maximum
    static let columns = 1...1024
}
