// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

#if canImport(UIKit)
    import UIKit

    extension PlateaGrid {
        /// Pause measurement under an app-owned overlay without forgetting delivered impressions.
        public var isImpressionTrackingPaused: Bool {
            get { gridView.configuration.isImpressionTrackingPaused }
            set {
                gridView.configuration.isImpressionTrackingPaused = newValue
                gridView.visibility?.paused = newValue
            }
        }

        /// Measure visible cell area and uninterrupted dwell time, once per section and slot.
        /// The default is at least half the cell for one second. Pass nil to end the session.
        /// Finite fractions are clamped to 0...1. Nonfinite values require full visibility.
        /// A nonpositive duration qualifies on the first matching sample. A fully hidden cell never qualifies.
        /// The combined alpha of the cell and its ancestors must exceed 0.01.
        /// Each sample uses the largest visible fraction among copies of a repeated placement.
        public func onImpression(
            minimumVisibleFraction: Double = 0.5,
            minimumDuration: Duration = .seconds(1),
            perform: (@MainActor (GridImpression) -> Void)?
        ) {
            let grid = gridView
            grid.visibility?.setVisible(false)
            grid.visibility = perform.map { handler in
                GridVisibility(
                    view: collectionView, environment: grid.environment, fraction: minimumVisibleFraction,
                    duration: minimumDuration,
                    identifier: { [weak grid] path in grid?.source?.itemIdentifier(for: path) },
                    perform: handler)
            }
            grid.visibility?.paused = isImpressionTrackingPaused
            grid.visibility?.setVisible(grid.appeared)
        }

        /// Begin another reporting session using the current handler and thresholds.
        /// Calling this from the handler discards the remaining events from the previous session.
        public func resetImpressions() { gridView.visibility?.reset() }
    }
#endif
