// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

#if canImport(UIKit)
    import Platea
    import PlateaSwiftUI
    import SwiftUI
    import Testing
    import UIKit

    @MainActor
    final class BridgeProbe {
        weak var grid: PlateaController?
        var registrations = 0
        var selections: [String] = []
        var failures: [GridError] = []
        var refreshes = 0

        var holdRefresh = false
        var refreshCancelled = false

        func refresh() async {
            refreshes += 1
            guard holdRefresh else { return }
            do {
                try await Task.sleep(for: .seconds(10))
            } catch is CancellationError {
                refreshCancelled = true
            } catch {
                Issue.record(error)
            }
        }

        func screen(_ rows: [Poster], tag: String, loading: Bool = false, allowsRefresh: Bool = true) -> some View {
            let sections = [GridSection(id: "list", layout: .fitted(estimatedHeight: 55), items: rows)]
            return PlateaView<String>(sections) { value in
                self.selections.append(tag + value)
            } onError: { error in
                if let error = error as? GridError { self.failures.append(error) }
            } configure: { grid, send in
                self.grid = grid
                self.registrations += 1
                try grid.registerHosting(Poster.self) { item in
                    Text(item.title).padding()
                } onSelect: { selection in
                    send(selection.model.title)
                }
            }
            .loading(loading)
            .transformEnvironment(\.self) { environment in
                if !allowsRefresh { environment = EnvironmentValues() }
            }
            .refreshable { await self.refresh() }
        }
    }
#endif
