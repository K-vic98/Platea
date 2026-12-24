// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

#if canImport(UIKit)
    import UIKit

    @MainActor
    final class GridVisibility {
        private var sceneObservation: GridObservation?
        typealias Handler = @MainActor (GridImpression) -> Void
        private let start = ContinuousClock.now
        private var session = 0
        private var meter: ImpressionMeter
        private let perform: Handler
        private(set) var link: CADisplayLink?
        private weak var view: UICollectionView?
        private let identifier: @MainActor (IndexPath) -> CellID?
        private weak var deactivatingScene: UIWindowScene?
        private var appeared = false
        var paused = false { didSet { updateClock() } }

        init(
            view: UICollectionView, environment: GridEnvironment, fraction: Double, duration: Duration,
            identifier: @escaping @MainActor (IndexPath) -> CellID?, perform: @escaping Handler
        ) {
            self.view = view
            self.identifier = identifier
            self.perform = perform
            self.meter = ImpressionMeter(fraction: fraction, duration: duration)
            sceneObservation = environment.observeScene(of: view) { [weak self] active in
                guard let self else { return }
                // During willDeactivate the scene can still report foregroundActive.
                deactivatingScene = active ? nil : self.view?.window?.windowScene
                updateClock()
            }
        }

        func setVisible(_ visible: Bool) {
            // A detached view can miss didActivate. On re-entry trust the current window's state.
            if visible && !appeared { deactivatingScene = nil }
            appeared = visible
            updateClock()
        }

        func reset() {
            session += 1
            meter.reset()
        }

        private func stop() {
            link?.invalidate()
            link = nil
            meter.interrupt()
        }

        private func updateClock() {
            guard appeared, !paused, let window = view?.window else {
                stop()
                return
            }
            if let scene = window.windowScene, scene === deactivatingScene || scene.activationState != .foregroundActive
            {
                stop()
                return
            }
            guard link == nil else { return }
            let target = Tick()
            target.owner = self
            let clock = CADisplayLink(target: target, selector: #selector(Tick.fire))
            clock.preferredFrameRateRange = CAFrameRateRange(minimum: 10, maximum: 15, preferred: 12)
            clock.add(to: .main, forMode: .common)
            link = clock
        }

        func sample() {
            guard let view, let window = view.window, let clock = link else {
                meter.interrupt()
                return
            }
            // Conversion can turn an over-inset rectangle back into a positive area.
            let bounds = view.bounds.inset(by: view.adjustedContentInset)
            guard bounds.size.width > 0, bounds.size.height > 0 else {
                meter.interrupt()
                return
            }
            // Adjusted insets already reflect the collection's safe area policy.
            let viewport = Viewport(bounds: view.convert(bounds, to: window).intersection(window.bounds))
            guard let shared = viewport.clipped(from: view, in: window) else {
                meter.interrupt()
                return
            }
            var visible: [ImpressionMeter.Placement: Double] = [:]
            for cell in view.visibleCells {
                guard let path = view.indexPath(for: cell), let id = identifier(path),
                    let clipped = shared.clipped(from: cell, upTo: view, in: window)
                else { continue }
                let frame = cell.convert(cell.bounds, to: window)
                let ratio = ImpressionMeter.visibleFraction(of: frame, in: clipped.bounds)
                let key = ImpressionMeter.Placement(section: id.section, slot: id.slot)
                visible[key] = max(visible[key] ?? 0, ratio)
            }
            let events = meter.sample(visible, at: start.duration(to: .now))
            let sampledSession = session
            for event in events {
                // A callback can start a new session without stopping the display link.
                guard session == sampledSession else { return }
                if link === clock {
                    perform(event)
                } else {
                    meter.retry(event)
                }
            }
        }
    }
#endif
