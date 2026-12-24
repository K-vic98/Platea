// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

#if canImport(UIKit)
    import Platea
    import PlateaSwiftUI
    import SwiftUI
    import Testing
    import UIKit

    @MainActor
    extension PlateaControllerTests {
        @Test("An embedded UIKit grid can show a SwiftUI row without a selection handler")
        func embeddedHostedRow() async throws {
            let host = UIViewController()
            let grid = PlateaGridView(frame: CGRect(x: 0, y: 120, width: 300, height: 200))
            host.view.addSubview(grid)
            try grid.registerHosting(Poster.self) { Text($0.title) }
            try grid.render([.init(id: "row", layout: .list, items: [Poster("a")])])
            let window = try testWindow(height: 480)
            try await window.showForTesting(host)
            defer { window.isHidden = true }
            try await eventually { grid.visibleCell(in: "row", slotID: "a")?.contentConfiguration != nil }
            grid.collectionView(grid.collectionView, performPrimaryActionForItemAt: IndexPath(item: 0, section: 0))
            #expect(!host.children.contains { $0 is PlateaController })
            #expect(grid.collectionView.numberOfItems(inSection: 0) == 1)
        }
    }
#endif
