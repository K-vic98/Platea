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
        @Test("Removing the SwiftUI host cancels an active refresh and detaches its control")
        func teardownDuringRefresh() async throws {
            let probe = BridgeProbe()
            probe.holdRefresh = true
            let host = UIHostingController(rootView: AnyView(probe.screen([Poster("42")], tag: "")))
            let window = try testWindow(height: 844)
            try await window.showForTesting(host)
            defer { window.isHidden = true }
            try await settle { probe.grid?.collectionView.refreshControl != nil }
            let view = try #require(probe.grid?.collectionView)
            let control = try #require(view.refreshControl)
            control.beginRefreshing()
            control.sendActions(for: .valueChanged)
            try await settle { probe.refreshes == 1 }
            host.rootView = AnyView(EmptyView())
            try await settle { probe.refreshCancelled }
            #expect(view.refreshControl == nil)
            #expect(!control.isRefreshing)
        }

        @Test("SwiftUI toggles the first-load spinner without reinstalling its refresh control")
        func bridgeLoading() async throws {
            let probe = BridgeProbe()
            let host = UIHostingController(rootView: probe.screen([], tag: "", loading: true))
            let window = try testWindow(height: 600)
            try await window.showForTesting(host)
            defer { window.isHidden = true }
            let grid = try #require(probe.grid)
            let view = grid.collectionView
            let spinner = try #require(view.subviews.compactMap { $0 as? UIActivityIndicatorView }.first)
            let control = try #require(view.refreshControl)
            #expect(spinner.isAnimating)
            host.rootView = probe.screen([], tag: "", loading: false)
            try await settle { spinner.superview == nil }
            #expect(view.refreshControl === control && probe.registrations == 1)
            probe.holdRefresh = true
            control.sendActions(for: .valueChanged)
            try await settle { probe.refreshes == 1 }
            host.rootView = probe.screen([], tag: "", allowsRefresh: false)
            try await settle { view.refreshControl == nil && probe.refreshCancelled }
            host.rootView = probe.screen([], tag: "")
            try await settle { view.refreshControl != nil }
            #expect(view.refreshControl !== control && probe.registrations == 1)
        }

        @Test("SwiftUI respects a configured refresh control and a custom loading view")
        func bridgeCustomControls() async throws {
            let probe = BridgeProbe()
            let custom = UIRefreshControl()
            let indicator = UILabel()
            indicator.text = "Loading"
            let screen = PlateaView<Void>([], onAction: { _ in }, onError: { Issue.record($0) }) { grid, _ in
                probe.grid = grid
                grid.loadingIndicator = indicator
                grid.onRefresh(using: custom) { await probe.refresh() }
            }
            .loading(true)
            .refreshable { Issue.record("The configured handler owns this gesture") }
            let host = UIHostingController(rootView: AnyView(screen))
            let window = try testWindow(height: 600)
            try await window.showForTesting(host)
            defer { window.isHidden = true }
            let view = try #require(probe.grid?.collectionView)
            #expect(indicator.superview === view && view.refreshControl === custom)
            custom.sendActions(for: .valueChanged)
            try await settle { probe.refreshes == 1 }
            host.rootView = AnyView(EmptyView())
            try await settle { view.refreshControl == nil && indicator.superview == nil }
        }
    }
#endif
