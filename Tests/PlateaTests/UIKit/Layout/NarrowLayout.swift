// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

#if canImport(UIKit)
    import UIKit

    @MainActor
    final class NarrowLayout: NSObject, NSCollectionLayoutEnvironment, NSCollectionLayoutContainer {
        var container: any NSCollectionLayoutContainer { self }
        let traitCollection = UITraitCollection()
        let contentSize = CGSize(width: 20, height: 100)
        var effectiveContentSize: CGSize { contentSize }
        let contentInsets = NSDirectionalEdgeInsets.zero
        let effectiveContentInsets = NSDirectionalEdgeInsets.zero
    }
#endif
