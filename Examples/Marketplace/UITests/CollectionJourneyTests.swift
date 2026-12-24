// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

import CoreImage
import Foundation
import Testing
import UIKit
import XCUIAutomation

extension MarketAccessibilityTests {
    private func lot(_ id: Int) -> XCUIElement {
        app.descendants(matching: .any)["lot-\(id)"].firstMatch
    }

    private func launch(_ arguments: String...) async throws {
        app.launchArguments = ["-AppleLanguages", "(en)"] + arguments
        app.launch()
        try #require(await lot(0).appears(within: 10))
    }

    private func choose(_ title: String) async throws {
        let action = app.buttons[title].firstMatch
        try #require(await action.appears())
        action.tap()
    }

    @Test("Switch between a two-column shop and accessible rows", arguments: [false, true], [false, true])
    func textAndAppearance(largeText: Bool, dark: Bool) async throws {
        defer { app.terminate() }
        let category = largeText ? "UICTContentSizeCategoryAccessibilityXXXL" : "UICTContentSizeCategoryL"
        let style = dark ? "dark" : "light"
        app.launchEnvironment["BEANS_TEST_APPEARANCE"] = style
        try await launch("-UIPreferredContentSizeCategoryName", category)
        try #require(await lot(1).appears())
        let first = lot(0).frame
        let second = lot(1).frame
        let layout = largeText ? "list" : "grid"
        let shot = app.screenshot()
        Attachment.record(shot.pngRepresentation, named: "Shop-\(style)-\(layout).png")
        try checkBackground(shot, dark: dark)
        #expect(lot(0).label.contains("Ethiopia Guji"))
        #expect(lot(1).label.contains("Brazil Cerrado"))
        if largeText {
            #expect(first.width > app.frame.width * 0.8)
            #expect(first.maxY <= second.minY + 1)
        } else {
            #expect(first.maxX < second.minX)
            #expect(abs(first.minY - second.minY) < 1)
        }
    }

    // A simulator can report a changed appearance while the app still draws the previous one.
    private func checkBackground(_ shot: XCUIScreenshot, dark: Bool) throws {
        let image = CIImage(cgImage: try #require(shot.image.cgImage))
        let area = CGRect(x: 0, y: image.extent.height * 0.8, width: 4, height: image.extent.height * 0.08)
        let average = image.applyingFilter("CIAreaAverage", parameters: [kCIInputExtentKey: CIVector(cgRect: area)])
        var pixel = [UInt8](repeating: 0, count: 4)
        CIContext().render(
            average, toBitmap: &pixel, rowBytes: 4, bounds: average.extent, format: .RGBA8,
            colorSpace: CGColorSpaceCreateDeviceRGB())
        let brightness = pixel.prefix(3).map(Int.init).reduce(0, +) / 3
        #expect(dark ? brightness < 100 : brightness > 155)
    }

    @Test("Open the inserted product after a diffable update and restore the original shelf")
    func updateAndRestore() async throws {
        defer { app.terminate() }
        try await launch()
        let price = lot(3)
        try #require(await price.appears())
        let original = price.label
        #expect(original.contains("$16.00"))
        #expect(lot(0).frame.minY < lot(2).frame.minY)
        try await choose("Update shelf")
        let guest = lot(26)
        try #require(await guest.appears())
        #expect(await lot(1).disappears())
        #expect(lot(2).frame.minY < lot(0).frame.minY)
        #expect(price.label.contains("$13.00, previously $16.00"))
        guest.tap()
        let detail = app.staticTexts["Rwanda Kivu"]
        try #require(await app.buttons["add-to-cart"].appears())
        try #require(await detail.appears())
        app.navigationBars.buttons.firstMatch.tap()
        try #require(await app.buttons["add-to-cart"].disappears())
        try await choose("Restore shelf")
        try #require(await lot(1).appears())
        #expect(await guest.disappears())
        #expect(price.label == original)
        #expect(lot(0).frame.minY < lot(2).frame.minY)
    }

    @Test("Retry a failed request without losing the Decaf filter or list layout")
    func retryFilteredList() async throws {
        defer { app.terminate() }
        try await launch()
        try await choose("Filter coffee")
        try await choose("Decaf")
        try #require(await lot(0).disappears())
        try await choose("View and sort")
        try await choose("List")
        try await checkDecafList()

        try await choose("View and sort")
        try await choose("Demo")
        try await choose("Simulate a loading error")
        let retry = app.descendants(matching: .any)["You’re offline. Try again"].firstMatch
        try #require(await retry.appears())
        #expect(!lot(3).exists)
        Attachment.record(app.screenshot().pngRepresentation, named: "Shop-retry.png")
        retry.tap()
        try #require(await retry.disappears())
        try await checkDecafList()
    }

    private func checkDecafList() async throws {
        try #require(await lot(3).appears())
        try #require(await lot(10).appears())
        #expect(!lot(0).exists)
        #expect(app.navigationBars["Decaf"].exists)
        #expect(lot(3).label.contains("Colombia Huila"))
        #expect(lot(3).frame.width > app.frame.width * 0.8)
        #expect(lot(3).frame.maxY <= lot(10).frame.minY + 1)
    }

    @Test("Preserve independent shelf positions through insert, failure, retry and removal")
    func independentShelves() async throws {
        defer { app.terminate() }
        try await launch("-discover")
        try #require(await lot(1).appears())
        try #require(await lot(3).appears())
        let leading = lot(0).frame.minX
        drag(from: lot(2), to: lot(0))
        drag(from: lot(4), to: lot(1))
        try checkShelves(leading)
        try await choose("Loading options")
        try await choose("Insert guest coffee")
        try checkShelves(leading)

        try await choose("Loading options")
        try await choose("Fail one shelf")
        let retry = app.descendants(matching: .any)["retry-Espresso"].firstMatch
        try #require(await retry.appears())
        try checkShelves(leading)
        Attachment.record(app.screenshot().pngRepresentation, named: "Discover-retry.png")
        retry.tap()
        try #require(await retry.disappears())
        try checkShelves(leading)

        try await choose("Loading options")
        try await choose("Remove guest coffee")
        try checkShelves(leading)
    }

    private func drag(from: XCUIElement, to: XCUIElement) {
        let center = CGVector(dx: 0.5, dy: 0.5)
        from.coordinate(withNormalizedOffset: center).press(
            forDuration: 0.1, thenDragTo: to.coordinate(withNormalizedOffset: center),
            withVelocity: .slow, thenHoldForDuration: 0.3)
    }

    private func checkShelves(_ leading: CGFloat) throws {
        for id in [2, 4] {
            let item = lot(id)
            // The context menu can still cover the rail during a diffable update.
            try #require(item.isHittable || item.wait(for: \.isHittable, toEqual: true, timeout: 5))
            try #require(abs(item.frame.minX - leading) < 16)
        }
    }

    @Test("Cross the end of a repeating Decaf grid and open the repeated coffee")
    func repeatCatalog() async throws {
        defer { app.terminate() }
        try await launch()
        try await choose("Filter coffee")
        try await choose("Decaf")
        try #require(await lot(0).disappears())
        try #require(await lot(23).appears())
        let copies = app.descendants(matching: .any).matching(identifier: "lot-3")
        try #require(copies.count == 1)
        try await choose("View and sort")
        try await choose("Demo")
        try await choose("Repeat catalog")
        let grid = app.collectionViews["marketplace"]
        grid.swipeUp(velocity: .slow)
        let visible = copies.allElementsBoundByIndex
        try #require(visible.count > 1, "The four Decaf coffees must repeat beyond their last row")
        let repeated = try #require(visible.last(where: { $0.isHittable }))
        let originalFrame = repeated.frame
        Attachment.record(app.screenshot().pngRepresentation, named: "Catalog-repeat.png")
        #expect(repeated.label.contains("Colombia Huila"))
        repeated.tap()
        try #require(await app.buttons["add-to-cart"].appears())
        #expect(app.staticTexts["Colombia Huila"].exists)
        app.navigationBars.buttons.firstMatch.tap()
        try #require(await app.buttons["add-to-cart"].disappears())
        #expect(
            copies.allElementsBoundByIndex.contains { $0.isHittable && abs($0.frame.midY - originalFrame.midY) < 3 })
    }
}
