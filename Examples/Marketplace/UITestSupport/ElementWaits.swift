// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

import XCUIAutomation

// Give the UI test runner a turn between interactions. Only poll when a transition is still in progress.
extension XCUIElement {
    func appears(within timeout: Double = 5) async -> Bool {
        await Task.yield()
        return exists || waitForExistence(timeout: timeout)
    }

    func disappears() async -> Bool {
        await Task.yield()
        return !exists || waitForNonExistence(timeout: 5)
    }
}
