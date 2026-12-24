// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

#if canImport(UIKit)
    import Testing

    @MainActor
    extension PlateaControllerTests {
        func eventually(_ condition: () -> Bool, sourceLocation: SourceLocation = #_sourceLocation) async throws {
            try await poll(condition, attempts: 150, interval: .milliseconds(10), sourceLocation: sourceLocation)
        }

        func waitUntil(_ condition: () -> Bool, sourceLocation: SourceLocation = #_sourceLocation) async throws {
            try await poll(condition, attempts: 90, interval: .milliseconds(20), sourceLocation: sourceLocation)
        }

        func settle(_ condition: () -> Bool, sourceLocation: SourceLocation = #_sourceLocation) async throws {
            try await poll(condition, attempts: 100, interval: .milliseconds(20), sourceLocation: sourceLocation)
        }

        private func poll(
            _ condition: () -> Bool, attempts: Int, interval: Duration, sourceLocation: SourceLocation
        ) async throws {
            for _ in 0..<attempts {
                if condition() { return }
                try await Task.sleep(for: interval)
            }
            try #require(condition(), sourceLocation: sourceLocation)
        }
    }
#endif
