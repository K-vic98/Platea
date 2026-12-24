// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

import Foundation
import Testing
import UIKit
import XCUIAutomation

@MainActor
struct DuoTests {
    private let app = XCUIApplication()

    @Test("Unfold in a detail, return to its centered poster and fold the grid back")
    func cinema() async throws {
        #if targetEnvironment(simulator)
            let hinge = try #require(XCUIDevice.shared.hinge, "Run this check on iPhone Duo Simulator")
            guard #available(iOS 27.3, *) else {
                Issue.record("Duo hinge automation requires the iOS 27.3 simulator runtime")
                return
            }
            let initialAngle = hinge.angle
            let device = XCUIDevice.shared
            let orientation = device.orientation
            defer {
                app.terminate()
                hinge.angle = initialAngle
                if orientation.isValidInterfaceOrientation && orientation != .portrait {
                    device.orientation = orientation
                }
            }
            hinge.angle = 0
            device.orientation = .portrait
            app.launchArguments = [
                "-cinema", "-AppleLanguages", "(en)", "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryL",
            ]
            app.launchEnvironment["BEANS_RESTORE_FILM"] = "mist"
            app.launch()
            let selected = film("mist")
            try #require(selected.waitForExistence(timeout: 10))
            let compactWidth = app.frame.width
            try await checkGrid(columns: 2)
            try await checkCenter(columns: 2)
            Attachment.record(app.screenshot().pngRepresentation, named: "Cinema selected.png")
            selected.tap()
            let detail = app.staticTexts["detail-mist"]
            try #require(detail.waitForExistence(timeout: 5))
            let titleWidth = detail.frame.width
            // On Duo, the system back button can live in the side toolbar.
            let back = app.descendants(matching: .any)["BackButton"].firstMatch
            hinge.angle = .pi
            // The outer window resizes before the detail finishes moving between displays.
            try await waitFor("The same film should expand on the inner display") {
                self.app.frame.width > compactWidth && detail.exists && detail.frame.width > titleWidth
            }
            try #require(back.waitForExistence(timeout: 5))
            try #require(back.wait(for: \.isHittable, toEqual: true, timeout: 5))
            Attachment.record(app.screenshot().pngRepresentation, named: "Cinema detail.png")
            back.tap()
            try #require(detail.waitForNonExistence(timeout: 5))
            try await checkGrid(columns: 3)
            try await checkCenter(columns: 3)
            Attachment.record(app.screenshot().pngRepresentation, named: "Cinema expanded.png")
            hinge.angle = 0
            try await waitFor("Return to the cover display") { self.app.frame.width == compactWidth }
            try await checkGrid(columns: 2)
            try await checkCenter(columns: 2)
            Attachment.record(app.screenshot().pngRepresentation, named: "Cinema compact.png")
        #else
            Issue.record("Use iPhone Duo Simulator to automate both hinge directions")
        #endif
    }

    private func film(_ id: String) -> XCUIElement {
        app.descendants(matching: .any)["film-" + id].firstMatch
    }

    private func checkCenter(columns: Int) async throws {
        try await waitFor("After the Rain should remain centered") {
            let item = self.film("mist")
            let first = self.film("moon")
            let last = self.film(columns == 2 ? "forest" : "tide")
            guard item.exists, item.isHittable, first.exists, last.exists else { return false }
            let center = (first.frame.minX + last.frame.maxX) / 2
            return abs(item.frame.midX - center) < 3
        }
    }

    private func checkGrid(columns: Int) async throws {
        try await waitFor("Expected \(columns) columns of short films") {
            let first = self.film("moon")
            let second = self.film("forest")
            let third = self.film("tide")
            guard first.exists && second.exists && third.exists else { return false }
            let a = first.frame
            let b = second.frame
            let c = third.frame
            guard a.width > 0, abs(a.minY - b.minY) < 2, a.maxX < b.minX else { return false }
            if columns == 2 { return c.minY > a.maxY && abs(c.minX - a.minX) < 2 }
            return abs(a.minY - c.minY) < 2 && b.maxX < c.minX
        }
    }
}
