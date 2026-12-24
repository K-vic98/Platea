// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

#if canImport(UIKit) && !os(tvOS)
    import UIKit

    @MainActor
    final class GridRefresh {
        private weak var view: UICollectionView?
        let control: UIRefreshControl
        let isHosted: Bool
        private let action: @MainActor () async -> Void
        private var cleanup: (@MainActor @Sendable () -> Void)?
        private var task: Task<Void, Never>?

        init(
            in view: UICollectionView, control: UIRefreshControl, isHosted: Bool,
            action: @escaping @MainActor () async -> Void
        ) {
            self.view = view
            self.control = control
            self.isHosted = isHosted
            self.action = action
            let previousBounce = view.alwaysBounceVertical
            let identifier = UIAction.Identifier(UUID().uuidString)
            cleanup = { [weak view, weak control] in
                control?.removeAction(identifiedBy: identifier, for: .valueChanged)
                if let view, let control, view.refreshControl === control {
                    control.endRefreshing()
                    view.refreshControl = nil
                    view.alwaysBounceVertical = previousBounce
                }
            }
            view.alwaysBounceVertical = true
            view.refreshControl = control
            control.addAction(
                UIAction(identifier: identifier) { [weak self] _ in self?.begin() }, for: .valueChanged)
        }

        deinit {
            task?.cancel()
            if let cleanup { Task { @MainActor in cleanup() } }
        }

        private func begin() {
            guard task == nil, view?.refreshControl === control else { return }
            task = Task { @MainActor [weak self, action] in
                guard !Task.isCancelled else { return }
                await action()
                // A handler may cancel itself. Only a detached binding has lost ownership.
                guard let self, cleanup != nil else { return }
                if view?.refreshControl === control { control.endRefreshing() }
                task = nil
            }
        }

        func detach() {
            task?.cancel()
            cleanup?()
            cleanup = nil
        }
    }
#endif
