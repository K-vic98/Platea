// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

#if canImport(UIKit)
    import Platea
    import UIKit

    final class ArtworkCell: UICollectionViewCell, GridTransitionSourceProviding {
        var gridTransitionSource: UIView?
    }
#endif
