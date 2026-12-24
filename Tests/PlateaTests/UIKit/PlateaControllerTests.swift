// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

#if canImport(UIKit)
    import Platea
    import Testing
    import UIKit

    @Suite(.serialized)
    @MainActor
    struct PlateaControllerTests {
        func testWindow(height: CGFloat) throws -> UIWindow {
            let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
            let scene = try #require(scenes.first { $0.activationState == .foregroundActive } ?? scenes.first)
            let window = UIWindow(windowScene: scene)
            window.frame = CGRect(x: 0, y: 0, width: 390, height: height)
            return window
        }

        func window(for grid: PlateaController) async throws -> UIWindow {
            try grid.register(Poster.self, cell: UICollectionViewCell.self) { cell, model in
                cell.accessibilityLabel = model.slotID
            }
            let window = try testWindow(height: 744)
            try await window.showForTesting(grid)
            return window
        }
    }
#endif
