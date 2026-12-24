// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

#if canImport(UIKit)
    import Testing
    import UIKit
    @testable import Platea

    @MainActor
    extension PlateaControllerTests {
        @Test("Releasing a carousel timer cancels a pending delay even when sleep returns normally")
        func timerLifetime() async throws {
            let delay = ManualDelay()
            defer { delay.finish() }
            var cancelled = false
            var timer: CarouselTimer? = CarouselTimer()
            timer?.delay = 5
            timer?.schedule { duration in
                try? await delay.sleep(duration)
                cancelled = Task.isCancelled
            } advance: {
                Issue.record("A released timer advanced the carousel")
            }
            try await eventually { delay.requests == [.seconds(5)] }
            timer = nil
            try await eventually { cancelled }
        }

        @Test("An unrepresentable delay leaves the carousel under manual control")
        func oversizedDelay() async throws {
            let delay = ManualDelay()
            var environment = GridSettingsProbe().environment
            environment.sleep = delay.sleep
            let (window, cell, pages) = try await carousel(environment, delay: .greatestFiniteMagnitude)
            defer {
                window.isHidden = true
                delay.finish()
            }
            let first = try #require(focused(pages))
            first.advance()
            try await eventually { focused(pages)?.accessibilityLabel == "1" }
            #expect(delay.requests.isEmpty)
            cell.setVisible(false)
        }

        @Test("A preview that pauses on focus starts no delay until the next page")
        func pauseOnFocus() async throws {
            let delay = ManualDelay()
            var environment = GridSettingsProbe().environment
            environment.sleep = delay.sleep
            let (window, cell, pages) = try await carousel(environment, delay: 5, pauseFirst: true)
            defer {
                window.isHidden = true
                delay.finish()
            }
            let first = try #require(focused(pages))
            first.advance()
            try await eventually { focused(pages)?.accessibilityLabel == "1" && !delay.requests.isEmpty }
            #expect(delay.requests == [.seconds(5)])
            cell.setVisible(false)
        }

        @Test("A preview pauses automatic paging until the focused page explicitly advances")
        func previewPause() async throws {
            let probe = GridSettingsProbe()
            let delay = ManualDelay()
            var environment = probe.environment
            environment.sleep = delay.sleep
            let (window, cell, pages) = try await carousel(environment, delay: 5)
            defer {
                window.isHidden = true
                delay.finish()
            }
            try await eventually { delay.requests == [.seconds(5)] }
            let first = try #require(focused(pages))
            first.pauseAutoAdvance()
            probe.settings.reduceMotion = true
            probe.send(UIAccessibility.reduceMotionStatusDidChangeNotification)
            probe.settings.reduceMotion = false
            probe.send(UIAccessibility.reduceMotionStatusDidChangeNotification)
            delay.finish()
            await Task.yield()
            #expect(focused(pages) === first)
            #expect(delay.requests.count == 1)
            first.advance()
            try await eventually { self.focused(pages)?.accessibilityLabel == "1" }
            try await eventually { delay.requests.count == 2 }
            first.pauseAutoAdvance()
            delay.finish()
            try await eventually { self.focused(pages)?.accessibilityLabel == "2" }
            cell.prepareForReuse()
            #expect(focused(pages) == nil)
            #expect(cell.collectionView(pages, numberOfItemsInSection: 0) == 0)
        }

        @Test("An interrupted transition restores focus only after layout and the default timer advances")
        func resumeAfterLayout() async throws {
            let (window, cell, pages) = try await carousel(GridSettingsProbe().environment, delay: 0.15)
            defer { window.isHidden = true }
            cell.setVisible(false)
            cell.setVisible(true)
            cell.scrollViewDidEndScrollingAnimation(pages)
            #expect(focused(pages) == nil)
            cell.layoutIfNeeded()
            #expect(focused(pages)?.accessibilityLabel == "0")
            try await eventually { focused(pages)?.accessibilityLabel == "1" }
            focused(pages)?.pauseAutoAdvance()
        }

        @Test("Motion changes restart an eligible timer and assistive traversal preserves the current page")
        func changeTraversal() async throws {
            let probe = GridSettingsProbe()
            let delay = ManualDelay()
            var environment = probe.environment
            environment.sleep = delay.sleep
            let (window, cell, pages) = try await carousel(environment, delay: 3)
            defer {
                window.isHidden = true
                delay.finish()
            }
            try await eventually { delay.requests.count == 1 }
            probe.settings.reduceMotion = true
            probe.send(UIAccessibility.reduceMotionStatusDidChangeNotification)
            delay.finish()
            let page = try #require(focused(pages))
            page.advance()
            #expect(focused(pages)?.accessibilityLabel == "1")
            cell.scrollViewWillBeginDragging(pages)
            cell.scrollViewDidEndDragging(pages, willDecelerate: true)
            probe.settings.voiceOver = true
            probe.send(UIAccessibility.voiceOverStatusDidChangeNotification)
            cell.scrollViewDidEndDecelerating(pages)
            cell.layoutIfNeeded()
            #expect(pages.numberOfItems(inSection: 0) == 3)
            #expect(focused(pages)?.accessibilityLabel == "1")
            probe.settings.voiceOver = false
            probe.send(UIAccessibility.voiceOverStatusDidChangeNotification)
            cell.layoutIfNeeded()
            #expect(pages.numberOfItems(inSection: 0) == 15)
            #expect(focused(pages)?.accessibilityLabel == "1")
            probe.settings.reduceMotion = false
            probe.send(UIAccessibility.reduceMotionStatusDidChangeNotification)
            try await eventually { delay.requests.count == 2 }
            cell.setVisible(false)
            delay.finish()
            #expect(focused(pages) == nil)
        }
    }
#endif
