// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

import Platea
import Testing
import UIKit

@testable import Marketplace

extension ShopScreenTests {
    @Test("Cinema scales neighbors, keeps the centered card and adapts to larger type")
    func cinemaLayout() async throws {
        let scene = try #require(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let window = UIWindow(windowScene: scene)
        let screen = CinemaController()
        screen.traitOverrides.preferredContentSizeCategory = .large
        try await window.showForTesting(screen)
        defer { window.isHidden = true }
        let grid = try #require(screen.view.subviews.compactMap { $0 as? PlateaGridView }.first)
        let view = grid.collectionView
        try await waitFor { grid.visibleCell(in: "featured", slotID: "mist") != nil }
        let side = try #require(grid.visibleCell(in: "featured", slotID: "mist"))
        let first = try #require(grid.visibleCell(in: "featured", slotID: "rift"))
        #expect(abs(first.transform.a - 1) < 0.01)
        if UIAccessibility.isReduceMotionEnabled {
            #expect(side.transform == .identity)
        } else {
            #expect(side.transform.a < 0.99)
            #expect(side.alpha < 0.9)
        }
        let poster = try #require(grid.visibleCell(in: "shorts", slotID: "moon"))
        #expect(poster.bounds.width <= view.bounds.width / 2)
        view.scrollToItem(at: .init(item: 1, section: 0), at: .centeredHorizontally, animated: false)
        try await waitFor { grid.railPositions["featured"] == "mist" }
        screen.traitOverrides.preferredContentSizeCategory = .accessibilityExtraExtraExtraLarge
        try await waitFor {
            guard let card = grid.visibleCell(in: "shorts", slotID: "moon") else { return false }
            return card.bounds.width > view.bounds.width * 0.8 && card.bounds.height >= 360
        }
        #expect(grid.railPositions["featured"] == "mist")
    }

    @Test("Keep the second film and its live transition source while resizing the Cinema grid")
    func cinemaResize() async throws {
        let scene = try #require(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let window = UIWindow(windowScene: scene)
        let screen = CinemaController()
        screen.traitOverrides.preferredContentSizeCategory = .large
        try await window.showForTesting(screen)
        defer { window.isHidden = true }
        let grid = try #require(screen.view.subviews.compactMap { $0 as? PlateaGridView }.first)
        let view = grid.collectionView
        screen.view.autoresizingMask = []

        func resize(width: CGFloat, columns: Int) async throws {
            screen.view.frame = CGRect(x: 0, y: 0, width: width, height: 900)
            screen.view.layoutIfNeeded()
            try await waitFor {
                guard view.bounds.width == width, let first = grid.visibleCell(in: "shorts", slotID: "moon"),
                    let second = grid.visibleCell(in: "shorts", slotID: "forest")
                else { return false }
                let row = first.frame
                let other = second.frame
                guard row.maxX < other.minX, abs(row.minY - other.minY) < 1 else { return false }
                if columns == 2 { return other.maxX > width * 0.9 }
                guard let third = grid.visibleCell(in: "shorts", slotID: "tide") else { return false }
                return third.frame.minX > other.maxX && abs(third.frame.minY - row.minY) < 1
            }
        }

        try await waitFor { grid.visibleCell(in: "featured", slotID: "mist") != nil }
        view.scrollToItem(at: .init(item: 1, section: 0), at: .centeredHorizontally, animated: false)
        try await waitFor { grid.railPositions["featured"] == "mist" }
        for (width, columns) in [(760, 3), (375, 2)] {
            try await resize(width: CGFloat(width), columns: columns)
            try await waitFor {
                guard let artwork = grid.transitionSource(in: "featured", slotID: "mist") else { return false }
                let frame = artwork.convert(artwork.bounds, to: view)
                return artwork.window === window && abs(frame.midX - view.bounds.midX) < 2
                    && abs(frame.width - floor(CGFloat(width) * 0.84)) < 1
            }
            #expect(grid.railPositions["featured"] == "mist")
        }
    }
}
