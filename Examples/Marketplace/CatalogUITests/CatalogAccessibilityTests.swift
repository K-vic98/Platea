// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

import Foundation
import Testing
import XCUIAutomation

@MainActor
@Suite(.serialized)
struct CatalogAccessibilityTests {
    @Test("Audit a SwiftUI row hosted in a collection and open its brew guide")
    func hostedRows() async throws {
        let app = XCUIApplication()
        defer { app.terminate() }
        app.launch()
        let coffee = app.descendants(matching: .any)["coffee-0"].firstMatch
        try #require(await coffee.appears(within: 10))
        #expect(coffee.label.contains("Ethiopia Guji"))
        try app.performAccessibilityAudit()
        coffee.tap()
        // SwiftUI exposes the guide during presentation, before the sheet has settled.
        try #require(app.staticTexts["Brew guide"].waitForExistence(timeout: 5))
        try #require(app.buttons["Done"].wait(for: \.isHittable, toEqual: true, timeout: 5))
        try app.performAccessibilityAudit()
    }

    @Test("Recover from an empty search and keep the query after dismissing the matching brew guide")
    func searchAndReturn() async throws {
        let app = XCUIApplication()
        defer { app.terminate() }
        app.launchArguments = ["-AppleLanguages", "(en)"]
        app.launch()
        let rows = app.descendants(matching: .any)
        let first = rows["coffee-0"].firstMatch
        try #require(await first.appears(within: 10))
        let search = app.searchFields.firstMatch
        search.tap()
        search.typeText("nyerix")
        try #require(await first.disappears())
        let nyeri = rows["coffee-2"].firstMatch
        let empty = app.staticTexts.matching(
            NSPredicate(format: "label CONTAINS[c] %@ OR label == %@", "nyerix", "No matching coffee")
        ).firstMatch
        try #require(await empty.appears())
        #expect(!nyeri.exists)
        search.typeText(XCUIKeyboardKey.delete.rawValue)
        try #require(await nyeri.appears())
        #expect(await empty.disappears())
        #expect(nyeri.label.contains("Kenya Nyeri"))
        nyeri.tap()
        let guide = app.staticTexts["Brew guide"]
        try #require(await guide.appears())
        #expect(app.navigationBars["Kenya Nyeri"].exists)
        app.buttons["Done"].firstMatch.tap()
        try #require(await guide.disappears())
        #expect(nyeri.isHittable)
        #expect(!first.exists)
        #expect(search.value as? String == "nyeri")
    }
}
