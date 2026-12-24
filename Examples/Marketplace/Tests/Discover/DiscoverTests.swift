// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

import Platea
import Testing
import UIKit

@testable import Marketplace

extension ShopScreenTests {
    @Test("Fail only the middle shelf, reuse its real retry cell and keep the other two results")
    func independentShelves() async throws {
        let scene = try #require(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let window = UIWindow(windowScene: scene)
        let controller = DiscoverController(store: ShopStore())
        try await window.showForTesting(UINavigationController(rootViewController: controller))
        defer { window.isHidden = true }
        controller.loadViewIfNeeded()
        controller.reload(failMiddle: true)
        let view = controller.grid.collectionView
        let retry = IndexPath(item: 0, section: 3)
        try await waitFor { controller.shelves[2].phase == .ready }
        #expect(controller.shelves[0].activeRequest != nil)
        try await waitFor {
            controller.shelves[0].phase == .ready && controller.shelves[1].phase == .failed(.offline)
                && view.cellForItem(at: retry)?.accessibilityIdentifier == "retry-Espresso"
        }
        let header = IndexPath(item: 0, section: 0)
        #expect(!controller.grid.gridView.collectionView(view, canFocusItemAt: header))
        #expect(view.cellForItem(at: header)?.accessibilityTraits.contains(.header) == true)
        #expect(controller.grid.gridView.collectionView(view, canFocusItemAt: retry))
        #expect(view.cellForItem(at: retry)?.accessibilityLabel?.contains("Espresso") == true)
        let first = controller.shelves[0]
        let last = controller.shelves[2]
        controller.grid.gridView.collectionView(view, performPrimaryActionForItemAt: retry)
        #expect(controller.shelves[1].activeRequest != nil)
        #expect(!controller.grid.gridView.collectionView(view, canFocusItemAt: retry))
        try await waitFor { controller.shelves.allSatisfy { $0.phase == .ready } }
        #expect(controller.shelves[0] == first)
        #expect(controller.shelves[2] == last)
        #expect(view.numberOfSections == 6)
        controller.reload(policy: .init(execution: .parallel(maxConcurrent: 3), presentation: .together))
        try await Task.sleep(for: .milliseconds(700))
        #expect(controller.shelves.allSatisfy { $0.value == nil })
        try await waitFor { controller.shelves.allSatisfy { $0.phase == .ready } }
        #expect(controller.shelves[1].value?.allSatisfy { $0.brew == .espresso } == true)
        let before = controller.shelves
        controller.failEspresso()
        try await waitFor { controller.shelves[1].phase == .failed(.offline) }
        #expect(controller.shelves[1].value == before[1].value)
        #expect(controller.shelves[0] == before[0] && controller.shelves[2] == before[2])
    }
}
