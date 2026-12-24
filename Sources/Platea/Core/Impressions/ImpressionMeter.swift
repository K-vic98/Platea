// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

import Foundation

#if canImport(CoreGraphics)
    import CoreGraphics
#endif

struct ImpressionMeter {
    private let fraction: Double
    private let duration: Duration
    private var started: [Placement: Duration] = [:]
    private var delivered = Set<Placement>()

    init(fraction: Double, duration: Duration) {
        self.fraction = fraction.isFinite ? min(1, max(0, fraction)) : 1
        self.duration = max(.zero, duration)
    }

    // Intersection can standardize inverted rectangles or ignore a NaN coordinate.
    private static func isValid(_ rect: CGRect) -> Bool {
        let length = CGFloat.zero...CGFloat.greatestFiniteMagnitude
        return rect.origin.x.isFinite && rect.origin.y.isFinite
            && length.contains(rect.size.width) && length.contains(rect.size.height)
    }

    static func visibleFraction(of frame: CGRect, in viewport: CGRect) -> Double {
        guard isValid(frame), isValid(viewport) else { return 0 }
        let area = frame.width * frame.height
        guard area > 0, area.isFinite else { return 0 }
        let visible = frame.intersection(viewport)
        return min(1, Double(visible.width * visible.height / area))
    }

    /// Sample at nondecreasing times. A missing or below-threshold placement loses its start time.
    /// A positive visible fraction must meet the threshold for at least the full interval.
    mutating func sample(_ visible: [Placement: Double], at now: Duration) -> [GridImpression] {
        var next: [Placement: Duration] = [:]
        var events: [GridImpression] = []
        for (id, ratio) in visible where ratio > 0 && ratio >= fraction && !delivered.contains(id) {
            let since = started[id] ?? now
            let elapsed = now - since
            if elapsed >= duration {
                delivered.insert(id)
                events.append(.init(sectionID: id.section, slotID: id.slot, visibleFraction: ratio, duration: elapsed))
            } else {
                next[id] = since
            }
        }
        started = next
        return events
    }

    // A client can pause synchronously while a sample is being delivered.
    mutating func retry(_ event: GridImpression) {
        delivered.remove(Placement(section: event.sectionID, slot: event.slotID))
    }

    mutating func interrupt() { started.removeAll() }

    mutating func reset() {
        interrupt()
        delivered.removeAll()
    }
}
