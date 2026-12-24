// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

import Platea
import Testing
import UIKit

@testable import BeansTV

@MainActor
struct TVFocusTests {
    @Test("TV focus skips shelf titles and follows the same product after an insertion")
    func focusAcrossUpdates() async throws {
        let scene = try #require(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let grid = try #require(scene.windows.first { $0.isKeyWindow }?.rootViewController as? PlateaController)
        let view = grid.collectionView
        let header = IndexPath(item: 0, section: 0)
        let first = IndexPath(item: 0, section: 1)
        let second = IndexPath(item: 1, section: 1)
        defer { try? grid.render(TVCatalog.sections(Coffee.all)) }
        #expect(!grid.gridView.collectionView(view, canFocusItemAt: header))
        #expect(grid.gridView.collectionView(view, canFocusItemAt: first))
        let system = try #require(UIFocusSystem.focusSystem(for: view))
        view.layoutIfNeeded()
        let card = try #require(view.cellForItem(at: first))
        system.requestFocusUpdate(to: card)
        system.updateFocusIfNeeded()
        for _ in 0..<100 where !card.isFocused { try await Task.sleep(for: .milliseconds(20)) }
        try #require(card.isFocused)
        #expect(grid.gridView.indexPathForPreferredFocusedView(in: view) == first)
        try grid.render(TVCatalog.sections([.guest] + Coffee.all))
        for _ in 0..<100 where grid.gridView.indexPathForPreferredFocusedView(in: view) != second {
            try await Task.sleep(for: .milliseconds(20))
        }
        #expect(grid.gridView.indexPathForPreferredFocusedView(in: view) == second)
        view.layoutIfNeeded()
        let moved = try #require(view.cellForItem(at: second))
        for _ in 0..<100 where !moved.isFocused { try await Task.sleep(for: .milliseconds(20)) }
        #expect(moved.isFocused)
        #expect(moved.accessibilityIdentifier == "lot-0")
        #expect(moved.accessibilityLabel?.contains("Ethiopia Guji") == true)
        #expect(moved.accessibilityTraits.contains(.button))
        grid.gridView.collectionView(view, performPrimaryActionForItemAt: second)
        let detail = try #require(grid.presentedViewController as? UIAlertController)
        #expect(detail.title == "Ethiopia Guji")
        for _ in 0..<100 where detail.isBeingPresented { try await Task.sleep(for: .milliseconds(20)) }
        detail.dismiss(animated: false)
        for _ in 0..<100 where !moved.isFocused { try await Task.sleep(for: .milliseconds(20)) }
        #expect(moved.isFocused)
    }
}
