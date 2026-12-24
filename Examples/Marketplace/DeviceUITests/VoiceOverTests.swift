// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

import Foundation
import Testing
import XCUIAutomation

@MainActor
@Suite(.serialized)
struct VoiceOverTests {
    @Test("VoiceOver reads featured films in order and returns to the same title")
    func featuredFilms() throws {
        let app = XCUIApplication()
        defer { app.terminate() }
        app.launchArguments = ["-cinema", "-AppleLanguages", "(en)"]
        app.launch()
        try #require(app.descendants(matching: .any)["film-rift"].firstMatch.waitForExistence(timeout: 10))
        let voice = XCUIDevice.shared.voiceOverService
        let wasEnabled = voice.isEnabled
        if !wasEnabled { try voice.enable() }
        defer {
            if !wasEnabled {
                do { try voice.disable() } catch { Issue.record(error) }
            }
        }
        var spoken = try voice.currentSpeech().utterance
        for _ in 0..<12 where !spoken.contains("The Rift") {
            spoken = try voice.moveForward().utterance
        }
        try #require(spoken.contains("The Rift"))
        #expect(spoken.contains("Kenya"))
        let second = try voice.moveForward().utterance
        #expect(second.contains("After the Rain"))
        #expect(second.contains("Colombia"))
        let previous = try voice.moveBackward().utterance
        #expect(previous.contains("The Rift"))
    }

    @Test("VoiceOver presents one copy of each coffee and restores repetition when turned off")
    func finiteCatalog() async throws {
        let app = XCUIApplication()
        let voice = XCUIDevice.shared.voiceOverService
        try #require(!voice.isEnabled, "Start this simulator check with VoiceOver off")
        defer {
            if voice.isEnabled {
                do { try voice.disable() } catch { Issue.record(error) }
            }
            app.terminate()
        }
        app.launchArguments = [
            "-AppleLanguages", "(en)", "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryL",
        ]
        app.launch()
        let elements = app.descendants(matching: .any)
        let first = elements["lot-0"].firstMatch
        try #require(first.waitForExistence(timeout: 10))
        app.buttons["Filter coffee"].tap()
        app.buttons["Decaf"].tap()
        try #require(first.waitForNonExistence(timeout: 5))
        app.buttons["View and sort"].tap()
        app.buttons["Demo"].tap()
        app.buttons["Repeat catalog"].tap()

        let repeated = elements.matching(identifier: "lot-3")
        try await waitFor("Repetition should begin after the last page") { repeated.count > 1 }
        try voice.enable()
        try await waitFor("VoiceOver should expose each Decaf coffee exactly once") {
            [3, 10, 14, 23].allSatisfy { elements.matching(identifier: "lot-\($0)").count == 1 }
        }
        #expect(voice.isEnabled)
        try voice.disable()
        try await waitFor("Repetition should resume without a reload") { repeated.count > 1 }
    }
}
