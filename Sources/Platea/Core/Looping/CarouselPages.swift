// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

/// Maps logical pages to the repeated row used for continuous scrolling.
/// Empty and single-page rows never loop. VoiceOver and Switch Control
/// traverse one copy of each page so navigation has a clear end.
struct CarouselPages: Equatable, Sendable {
    // Five copies leave a neighbor on each side of the start and two outer copies for recentering.
    private static let loopingCopies = 5

    let count: Int
    let looping: Bool

    init(count: Int, voiceOver: Bool, switchControl: Bool) {
        precondition(count >= 0 && count <= Int.max / Self.loopingCopies)
        self.count = count
        looping = count > 1 && !voiceOver && !switchControl
    }

    var total: Int { looping ? count * Self.loopingCopies : count }

    /// Keep the logical page when the assistive navigation mode changes.
    func position(for index: Int) -> Int {
        let start = looping ? count * (Self.loopingCopies / 2) : 0
        return start + index % max(1, count)
    }

    func settled(at proposed: Int) -> Int {
        let clamped = max(0, min(total - 1, proposed))
        let isOuterCopy = clamped < count || clamped >= total - count
        guard looping, isOuterCopy else { return clamped }
        return position(for: clamped)
    }
}
