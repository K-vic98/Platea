// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

#if canImport(UIKit) && !os(tvOS)
    import UIKit

    /// Keeps a stable reuse identifier while replacing the client callbacks on every configuration.
    @MainActor
    struct CarouselPageProvider {
        private var pageRegistration: Any?
        private(set) var makePage: (@MainActor (UICollectionView, IndexPath, Int) -> GridCarouselPage)?
        private(set) var select: (@MainActor (Int) -> Void)?

        mutating func register<Page: GridCarouselPage>(
            _ page: Page.Type, configure: @escaping @MainActor (Page, Int) -> Void,
            onSelect: @escaping @MainActor (Int) -> Void
        ) {
            select = onSelect
            let registration =
                (pageRegistration as? UICollectionView.CellRegistration<Page, Int>)
                ?? UICollectionView.CellRegistration<Page, Int> { _, _, _ in }
            pageRegistration = registration
            makePage = { view, path, item in
                let page = view.dequeueConfiguredReusableCell(using: registration, for: path, item: item)
                configure(page, item)
                return page
            }
        }

        mutating func reset() {
            makePage = nil
            select = nil
        }
    }
#endif
