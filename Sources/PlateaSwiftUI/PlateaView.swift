// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

#if canImport(UIKit)
    import Platea
    import SwiftUI
    import UIKit

    /// A UIKit collection embedded in SwiftUI. The view owns one controller per SwiftUI identity.
    ///
    /// Configure registrations once and use the provided sender for events. The sender always
    /// calls the most recent action handler. Capture changing display values in item models.
    @MainActor
    public struct PlateaView<Action>: UIViewControllerRepresentable {
        /// A main-actor route from UIKit events to the latest SwiftUI action handler.
        public typealias Send = @MainActor (Action) -> Void

        private let sections: [GridSection]
        private var isLoading = false
        private let onAction: Send?
        private let onError: @MainActor (any Error) -> Void
        private let configure: @MainActor (PlateaController, @escaping Send) throws -> Void

        /// Register cells in `configure`. Invalid updates report an error asynchronously
        /// and leave the last valid screen visible. Change view identity to replace registrations.
        public init(
            _ sections: [GridSection],
            onAction: @escaping Send,
            onError: @escaping @MainActor (any Error) -> Void,
            configure: @escaping @MainActor (PlateaController, @escaping Send) throws -> Void
        ) {
            self.sections = sections
            self.onAction = onAction
            self.onError = onError
            self.configure = configure
        }

        /// Request an initial indicator while the grid has no cards.
        /// Set the controller's loadingIndicator during configuration to replace the system spinner.
        public func loading(_ isLoading: Bool) -> Self {
            var copy = self
            copy.isLoading = isLoading
            return copy
        }

        public func makeCoordinator() -> Coordinator { Coordinator() }

        public func makeUIViewController(context: Context) -> PlateaController {
            let grid = PlateaController()
            grid.preservesReadingPosition = true
            grid.collectionView.selfSizingInvalidation = .enabledIncludingConstraints
            let coordinator = context.coordinator
            coordinator.send = onAction
            do {
                try configure(grid) { [weak coordinator] in coordinator?.send?($0) }
            } catch {
                coordinator.configurationError = error
            }
            return grid
        }

        public func updateUIViewController(_ grid: PlateaController, context: Context) {
            let coordinator = context.coordinator
            coordinator.send = onAction
            #if !os(tvOS)
                coordinator.updateRefresh(context.environment.refresh, in: grid)
            #endif
            do {
                if let error = coordinator.configurationError { throw error }
                let snapshot = try GridSnapshot(sections)
                let animate =
                    coordinator.hasRendered && context.transaction.animation != nil
                    && !context.transaction.disablesAnimations && !context.environment.accessibilityReduceMotion
                try grid.render(snapshot, animated: animate)
                grid.isLoading = isLoading
                coordinator.didRender()
            } catch {
                coordinator.report(error, onError: onError)
            }
        }

        public static func dismantleUIViewController(_ grid: PlateaController, coordinator: Coordinator) {
            coordinator.dismantle(grid)
        }
    }

    extension PlateaView where Action == Never {
        /// Present a collection without an action channel. Configuration runs once per view identity.
        public init(
            _ sections: [GridSection],
            onError: @escaping @MainActor (any Error) -> Void,
            configure: @escaping @MainActor (PlateaController) throws -> Void
        ) {
            self.sections = sections
            self.onAction = nil
            self.onError = onError
            self.configure = { grid, _ in try configure(grid) }
        }
    }
#endif
