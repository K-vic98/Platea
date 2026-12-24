// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

import Foundation
import Testing

@testable import Platea

#if canImport(CoreGraphics)
    import CoreGraphics
#endif

struct ImpressionTests {
    private let a = ImpressionMeter.Placement(section: "recent", slot: "42")
    private let b = ImpressionMeter.Placement(section: "popular", slot: "42")

    @Test func areaUsesBothAxesAndExcludesZeroSize() {
        let frame = CGRect(x: 0, y: 0, width: 100, height: 100)
        #expect(ImpressionMeter.visibleFraction(of: frame, in: frame) == 1)
        #expect(ImpressionMeter.visibleFraction(of: frame, in: frame.offsetBy(dx: 50, dy: 50)) == 0.25)
        #expect(ImpressionMeter.visibleFraction(of: frame, in: frame.offsetBy(dx: 100, dy: 0)) == 0)
        #expect(ImpressionMeter.visibleFraction(of: .zero, in: frame) == 0)
    }

    @Test func invalidGeometryCannotQualifyAsFullyVisible() {
        let frame = CGRect(x: 0, y: 0, width: 100, height: 100)
        let invalid = [
            CGRect(x: CGFloat.nan, y: 0, width: 100, height: 100),
            CGRect(x: 0, y: CGFloat.nan, width: 100, height: 100),
            CGRect(x: 0, y: 0, width: CGFloat.infinity, height: 100),
            CGRect(x: 0, y: 0, width: 100, height: CGFloat.nan),
            CGRect(x: 100, y: 0, width: -100, height: 100),
            CGRect(x: 0, y: 100, width: 100, height: -100),
        ]
        for rect in invalid {
            #expect(ImpressionMeter.visibleFraction(of: rect, in: frame) == 0)
            #expect(ImpressionMeter.visibleFraction(of: frame, in: rect) == 0)
        }
    }

    @Test func durationThresholdIsInclusiveToTheNanosecond() {
        let threshold = Duration.microseconds(100)
        let start = Duration.seconds(100_000_000)
        var meter = ImpressionMeter(fraction: 0.5, duration: threshold)
        #expect(meter.sample([a: 0.5], at: start).isEmpty)
        #expect(meter.sample([a: 0.5], at: start + threshold - .nanoseconds(1)).isEmpty)
        #expect(meter.sample([a: 0.5], at: start + threshold).first?.duration == threshold)
    }

    @Test func timeMustBeContinuousAndLocalToEachPlacement() {
        var meter = ImpressionMeter(fraction: 0.5, duration: .seconds(1))
        #expect(meter.sample([a: 1, b: 0.5], at: .zero).isEmpty)
        #expect(meter.sample([a: 0.49, b: 1], at: .milliseconds(900)).isEmpty)
        let first = meter.sample([a: 1, b: 0.5], at: .seconds(1))
        #expect(
            first == [GridImpression(sectionID: "popular", slotID: "42", visibleFraction: 0.5, duration: .seconds(1))])
        #expect(meter.sample([b: 1], at: .milliseconds(1800)).isEmpty)
        #expect(meter.sample([a: 1, b: 1], at: .seconds(2)).isEmpty)
        meter.interrupt()
        #expect(meter.sample([a: 1, b: 1], at: .seconds(30)).isEmpty)
        #expect(meter.sample([a: 1, b: 1], at: .seconds(31)).map(\.sectionID) == ["recent"])
        #expect(meter.sample([:], at: .seconds(32)).isEmpty)
        #expect(meter.sample([a: 1], at: .seconds(33)).isEmpty)
        meter.reset()
        #expect(meter.sample([a: 1], at: .seconds(34)).isEmpty)
        #expect(meter.sample([a: 1], at: .seconds(35)).count == 1)
    }

    @Test func interruptedDeliveryRequiresANewContinuousInterval() throws {
        var meter = ImpressionMeter(fraction: 0.5, duration: .seconds(1))
        let visible = [a: 1.0, b: 1.0]
        #expect(meter.sample(visible, at: .zero).isEmpty)
        let events = meter.sample(visible, at: .seconds(1))
        try #require(events.count == 2)
        meter.interrupt()
        meter.retry(events[1])
        #expect(meter.sample(visible, at: .seconds(5)).isEmpty)
        #expect(meter.sample(visible, at: .seconds(6)) == [events[1]])
        #expect(meter.sample(visible, at: .seconds(7)).isEmpty)
    }

    @Test func resetInterruptsAnUnfinishedImpression() {
        var meter = ImpressionMeter(fraction: 0.5, duration: .seconds(1))
        #expect(meter.sample([a: 1], at: .zero).isEmpty)
        meter.reset()
        #expect(meter.sample([a: 1], at: .seconds(1)).isEmpty)
        #expect(meter.sample([a: 1], at: .seconds(2)).count == 1)
    }

    @Test func noInvisibleImpressionsEvenWithZeroThreshold() {
        var meter = ImpressionMeter(fraction: 0, duration: .zero)
        #expect(meter.sample([a: 0, b: 0.1], at: .zero).map(\.sectionID) == ["popular"])
        var strict = ImpressionMeter(fraction: .nan, duration: .zero)
        #expect(strict.sample([a: 0.99], at: .zero).isEmpty)
    }
}
