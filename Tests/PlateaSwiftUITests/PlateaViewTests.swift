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
        @Test("Reuse the host, update its event route, reject duplicate slots and recover")
        func swiftUIHost() async throws {
            let probe = BridgeProbe()
            let row = Poster("42")
            let host = UIHostingController(rootView: probe.screen([row], tag: "old "))
            let window = try testWindow(height: 844)
            try await window.showForTesting(host)
            defer { window.isHidden = true }
            let path = IndexPath(item: 0, section: 0)
            try await settle { probe.grid?.collectionView.cellForItem(at: path) != nil }
            let grid = try #require(probe.grid)
            let view = grid.collectionView
            let control = try #require(view.refreshControl)
            control.sendActions(for: .valueChanged)
            try await settle { probe.refreshes == 1 }
            grid.gridView.collectionView(view, performPrimaryActionForItemAt: path)
            host.rootView = probe.screen([row, row], tag: "invalid ")
            try await settle { probe.failures.count == 1 }
            #expect(probe.failures == [.duplicateSlot(section: "list", slot: "42")])
            #expect(view.numberOfItems(inSection: 0) == 1)
            grid.gridView.collectionView(view, performPrimaryActionForItemAt: path)
            host.rootView = probe.screen([Poster("23"), Poster("23")], tag: "next ")
            try await settle { probe.failures.count == 2 }
            #expect(probe.failures.last == .duplicateSlot(section: "list", slot: "23"))
            host.rootView = probe.screen([Poster("42", 42, "New"), Poster("43")], tag: "new ")
            try await settle { view.numberOfItems(inSection: 0) == 2 }
            grid.gridView.collectionView(view, performPrimaryActionForItemAt: path)
            #expect(probe.registrations == 1)
            #expect(probe.grid === grid)
            #expect(probe.selections == ["old First", "invalid First", "new New"])
            window.rootViewController = nil
        }

        @Test("A read-only SwiftUI screen infers Never and still reports invalid updates")
        func readOnlyHost() async throws {
            let probe = BridgeProbe()
            func screen(_ rows: [Poster]) -> some View {
                let sections = [GridSection(id: "list", layout: .list, items: rows)]
                let report: @MainActor (any Error) -> Void = { error in
                    if let error = error as? GridError { probe.failures.append(error) }
                }
                return PlateaView(sections, onError: report) { grid in
                    probe.grid = grid
                    probe.registrations += 1
                    try grid.registerHosting(Poster.self) { item in Text(item.title) }
                }
            }
            let row = Poster("one")
            let host = UIHostingController(rootView: screen([row]))
            let window = try testWindow(height: 620)
            try await window.showForTesting(host)
            defer { window.isHidden = true }
            let view = try #require(probe.grid?.collectionView)
            try await settle { view.numberOfSections == 1 }
            host.rootView = screen([row, row])
            try await settle { probe.failures == [.duplicateSlot(section: "list", slot: "one")] }
            #expect(view.numberOfItems(inSection: 0) == 1 && probe.registrations == 1)
        }

        @Test("A failed SwiftUI registration reports once per host identity")
        func configurationFailure() async throws {
            var errors: [GridError] = []
            func screen(_ slot: String) -> some View {
                PlateaView<Void>([.init(id: "row", layout: .list, items: [Poster(slot)])]) { _ in
                    Issue.record("Unexpected action")
                } onError: { error in
                    if let failure = error as? GridError { errors.append(failure) }
                } configure: { grid, _ in
                    try grid.registerHosting(Poster.self) { Text($0.slotID) }
                    try grid.registerHosting(Poster.self) { Text($0.slotID) }
                }
            }
            let window = try testWindow(height: 480)
            let host = UIHostingController(rootView: screen("one"))
            try await window.showForTesting(host)
            defer { window.isHidden = true }
            try await eventually { !errors.isEmpty }
            host.rootView = screen("two")
            host.view.layoutIfNeeded()
            await Task.yield()
            #expect(errors == [.alreadyRegistered(String(reflecting: Poster.self))])
        }

        @Test("An animated SwiftUI update respects the environment and preserves the hosted row")
        func animatedBridge() async throws {
            weak var controller: PlateaController?
            func screen(_ count: Int) -> some View {
                let models = (0..<count).map { Poster(String($0)) }
                return PlateaView<Void>([.init(id: "list", layout: .list, items: models)]) { _ in
                    Issue.record("Unexpected action")
                } onError: {
                    Issue.record($0)
                } configure: { grid, _ in
                    controller = grid
                    try grid.registerHosting(Poster.self) { Text($0.slotID) }
                }
                .transaction { $0.animation = .default }
            }
            let window = try testWindow(height: 480)
            let host = UIHostingController(rootView: screen(1))
            try await window.showForTesting(host)
            defer { window.isHidden = true }
            let grid = try #require(controller)
            let view = grid.collectionView
            try await eventually { view.numberOfSections == 1 && view.numberOfItems(inSection: 0) == 1 }
            host.rootView = screen(2)
            try await eventually { view.numberOfItems(inSection: 0) == 2 }
            grid.gridView.collectionView(view, performPrimaryActionForItemAt: .init(item: 0, section: 0))
            #expect(controller === grid)
        }
    }
#endif
