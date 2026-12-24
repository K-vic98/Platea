// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

import Foundation
import Testing

@testable import Platea

extension PlateaTests {
    @Test("VoiceOver and Switch Control traverse one copy of each logical page")
    func carouselPageOrder() throws {
        let scrolling = CarouselPages(count: 3, voiceOver: false, switchControl: false)
        try #require(scrolling.position(for: 7) == 7)
        let empty = CarouselPages(count: 0, voiceOver: false, switchControl: false)
        #expect(!empty.looping)
        #expect(empty.total == 0)
        #expect(empty.position(for: 0) == 0)
        #expect(empty.settled(at: 5) == 0)
        let single = CarouselPages(count: 1, voiceOver: false, switchControl: false)
        #expect(single.total == 1)
        #expect(!single.looping)
        #expect(single.position(for: 1) == 0)
        #expect(single.settled(at: 1) == 0)
        #expect(scrolling.total == 15)
        #expect(scrolling.settled(at: 3) == 3)
        #expect(scrolling.settled(at: 12) == 6)
        #expect(scrolling.settled(at: 2) == 8)
        #expect(scrolling.settled(at: 11) == 11)
        #expect(scrolling.settled(at: 13) == 7)
        for row in [
            CarouselPages(count: 3, voiceOver: true, switchControl: false),
            CarouselPages(count: 3, voiceOver: false, switchControl: true),
        ] {
            #expect(row.total == 3)
            #expect(row.position(for: 7) == 1)
            #expect(scrolling.position(for: row.position(for: 7)) == 7)
            #expect(row.settled(at: -1) == 0)
            #expect(row.settled(at: 3) == 2)
        }
    }

    @Test("The largest looping row clamps both ends before recentering")
    func carouselLimits() {
        let count = Int.max / 5
        let row = CarouselPages(count: count, voiceOver: false, switchControl: false)
        #expect(row.total == 5 * count)
        #expect(row.settled(at: Int.min) == 2 * count)
        #expect(row.settled(at: Int.max) == 3 * count - 1)
    }
}
