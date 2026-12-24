// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

#if canImport(UIKit)
    import UIKit

    @MainActor
    final class GridLoading {
        var requested = false
        var custom: UIView?
        private lazy var spinner = UIActivityIndicatorView(style: .large)
        private var displayed: UIView?

        func update(in view: UICollectionView, empty: Bool) {
            let next: UIView? = requested && empty ? (custom ?? spinner) : nil
            guard next !== displayed else { return }
            (displayed as? UIActivityIndicatorView)?.stopAnimating()
            displayed?.removeFromSuperview()
            displayed = nil
            guard let indicator = next, indicator.superview == nil, !view.isDescendant(of: indicator) else { return }
            displayed = indicator
            indicator.translatesAutoresizingMaskIntoConstraints = false
            view.addSubview(indicator)
            NSLayoutConstraint.activate([
                indicator.centerXAnchor.constraint(equalTo: view.frameLayoutGuide.centerXAnchor),
                indicator.centerYAnchor.constraint(equalTo: view.frameLayoutGuide.centerYAnchor),
            ])
            (indicator as? UIActivityIndicatorView)?.startAnimating()
        }
    }
#endif
