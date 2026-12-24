// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

import Testing
import XCUIAutomation

@MainActor
@Suite(.serialized)
struct TVRemoteTests {
    @Test("A TVUIKit shelf follows focus, presents its movie and restores focus on return")
    func cinema() async throws {
        let app = XCUIApplication()
        app.launchArguments += ["-cinema"]
        app.launch()
        defer { app.terminate() }
        let first = app.descendants(matching: .any)["film-rift"].firstMatch
        try #require(await first.appears(within: 10))
        try #require(first.wait(for: \.hasFocus, toEqual: true, timeout: 5))
        let remote = XCUIRemote.shared
        remote.press(.right)
        let next = app.descendants(matching: .any)["film-mist"].firstMatch
        try #require(next.wait(for: \.hasFocus, toEqual: true, timeout: 5))
        try #require(await app.staticTexts["preview-mist"].appears())
        try app.performAccessibilityAudit()
        #expect(!app.alerts.firstMatch.exists)
        remote.press(.select)
        let alert = app.alerts.firstMatch
        try #require(await alert.appears())
        try #require(alert.buttons["Done"].firstMatch.wait(for: \.hasFocus, toEqual: true, timeout: 5))
        let labels = [alert.label] + alert.descendants(matching: .any).allElementsBoundByIndex.map(\.label)
        #expect(labels.contains { $0.contains("After the Rain") })
        remote.press(.select)
        try #require(await alert.disappears())
        #expect(next.wait(for: \.hasFocus, toEqual: true, timeout: 5))
    }

    @Test("Remote navigation skips titles, opens a single detail and restores the original card")
    func remoteActivation() async throws {
        let app = XCUIApplication()
        app.launch()
        defer { app.terminate() }
        let coffee = app.descendants(matching: .any)["lot-0"].firstMatch
        try #require(await coffee.appears(within: 10))
        try #require(coffee.wait(for: \.hasFocus, toEqual: true, timeout: 5))
        try app.performAccessibilityAudit()
        let remote = XCUIRemote.shared
        remote.press(.right)
        let next = app.descendants(matching: .any)["lot-2"].firstMatch
        try #require(next.wait(for: \.hasFocus, toEqual: true, timeout: 5))
        #expect(!app.alerts.firstMatch.exists)
        remote.press(.select)
        let alert = app.alerts.firstMatch
        try #require(await alert.appears())
        try #require(alert.buttons["Done"].firstMatch.wait(for: \.hasFocus, toEqual: true, timeout: 5))
        // tvOS may expose the title on the alert or combine it with the message.
        let labels = [alert.label] + alert.descendants(matching: .any).allElementsBoundByIndex.map(\.label)
        #expect(labels.contains { $0.contains("Kenya Nyeri") }, "Alert labels: \(labels)")
        remote.press(.select)
        try #require(await alert.disappears())
        #expect(next.wait(for: \.hasFocus, toEqual: true, timeout: 5))
    }
}
