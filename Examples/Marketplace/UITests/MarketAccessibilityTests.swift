// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

import Testing
import XCUIAutomation

@MainActor
@Suite(.serialized)
struct MarketAccessibilityTests {
    let app = XCUIApplication()

    @Test("Audit the shop, detail and cart with the system accessibility engine")
    func shopAndDetail() async throws {
        defer { app.terminate() }
        app.launch()
        let first = app.descendants(matching: .any)["lot-0"].firstMatch
        try #require(await first.appears(within: 10))
        try app.performAccessibilityAudit()
        first.tap()
        let save = app.buttons["Add to favorites"]
        try #require(await save.appears())
        try app.performAccessibilityAudit()
        save.tap()
        try #require(await app.buttons["Remove from favorites"].appears())
        app.buttons["add-to-cart"].tap()
        let cart = app.tabBars.buttons["Cart"]
        try #require(await cart.appears())
        cart.tap()
        let quantity = app.steppers["quantity-0"]
        try #require(await quantity.appears())
        #expect(quantity.label.contains("Ethiopia Guji"))
        try app.performAccessibilityAudit()
    }

    @Test("Audit an actionable error in a partially loaded collection")
    func shelfRetry() async throws {
        defer { app.terminate() }
        app.launchArguments += ["-discover", "-failed-shelf"]
        app.launch()
        let retry = app.descendants(matching: .any)["retry-Espresso"].firstMatch
        try #require(await retry.appears(within: 10))
        try #require(await app.descendants(matching: .any)["lot-0"].firstMatch.appears(within: 10))
        try app.performAccessibilityAudit()
        retry.tap()
        try #require(await app.descendants(matching: .any)["lot-1"].firstMatch.appears())
    }

    @Test("Mirror the poster grid and restore the centered film in right-to-left layout")
    func mirroredCinema() async throws {
        defer { app.terminate() }
        app.launchArguments = ["-cinema", "-AppleTextDirection", "YES", "-NSForceRightToLeftWritingDirection", "YES"]
        app.launchEnvironment["BEANS_RESTORE_FILM"] = "mist"
        app.launch()
        let first = app.descendants(matching: .any)["film-moon"].firstMatch
        let second = app.descendants(matching: .any)["film-forest"].firstMatch
        let selected = app.descendants(matching: .any)["film-mist"].firstMatch
        try #require(await first.appears(within: 10))
        try #require(await second.appears())
        try #require(await selected.appears())
        #expect(first.frame.minX > second.frame.maxX)
        #expect(abs(selected.frame.midX - app.windows.firstMatch.frame.midX) < 3)
        selected.tap()
        let title = app.staticTexts["detail-mist"]
        try #require(await title.appears())
        app.navigationBars.buttons.firstMatch.tap()
        try #require(await title.disappears())
        try #require(await selected.appears())
        #expect(abs(selected.frame.midX - app.windows.firstMatch.frame.midX) < 3)
        app.navigationBars.buttons.firstMatch.tap()
        let favorites = app.buttons["Favorites"].firstMatch
        try #require(await favorites.appears())
        favorites.tap()
        #expect(await app.navigationBars["Favorites"].appears())
    }

    @Test("Swipe a centered shelf, open its current artwork and return to the same movie")
    func cinema() async throws {
        defer { app.terminate() }
        app.launchArguments += ["-cinema"]
        app.launch()
        let first = app.descendants(matching: .any)["film-rift"].firstMatch
        try #require(await first.appears(within: 10))
        try app.performAccessibilityAudit()
        first.swipeLeft(velocity: .slow)
        let next = app.descendants(matching: .any)["film-mist"].firstMatch
        try #require(await next.appears())
        #expect(abs(next.frame.midX - app.windows.firstMatch.frame.midX) < 3)
        next.tap()
        let detail = app.staticTexts["detail-mist"]
        try #require(await detail.appears())
        try app.performAccessibilityAudit()
        app.navigationBars.buttons.firstMatch.tap()
        try #require(await detail.disappears())
        #expect(abs(next.frame.midX - app.windows.firstMatch.frame.midX) < 3)
        let poster = app.descendants(matching: .any)["film-moon"].firstMatch
        try #require(await poster.appears())
        #expect(poster.frame.width < app.frame.width * 0.5)
        poster.tap()
        #expect(await app.staticTexts["detail-moon"].appears())
    }

    @Test("Switch tabs, search and close a product with the keyboard")
    func keyboardShortcuts() async throws {
        defer { app.terminate() }
        app.launch()
        try #require(await app.descendants(matching: .any)["lot-0"].firstMatch.appears(within: 10))
        app.typeKey("2", modifierFlags: .command)
        try #require(await app.staticTexts["No favorites yet"].appears())
        app.typeKey("3", modifierFlags: .command)
        try #require(await app.staticTexts["Your cart is empty"].appears())
        app.typeKey("1", modifierFlags: .command)
        let search = app.searchFields.firstMatch
        try #require(await search.appears())
        app.typeKey("f", modifierFlags: .command)
        search.typeText("nyeri")
        try #require(await app.descendants(matching: .any)["lot-0"].firstMatch.disappears())
        let product = app.descendants(matching: .any)["lot-2"].firstMatch
        try #require(await product.appears())
        product.tap()
        let save = app.buttons["Add to favorites"]
        try #require(await save.appears())
        app.typeKey("w", modifierFlags: .command)
        try #require(await save.disappears())
        #expect(await product.appears())
        #expect(search.value as? String == "nyeri")
    }
}
