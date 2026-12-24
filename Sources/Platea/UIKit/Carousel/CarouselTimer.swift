// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

#if canImport(UIKit) && !os(tvOS)
    import UIKit

    /// A preview can pause auto-advance until the current page loses focus.
    @MainActor
    final class CarouselTimer {
        private var task: Task<Void, Never>?
        private var paused = false
        var delay: TimeInterval?

        deinit { task?.cancel() }

        func schedule(
            sleep: @escaping @MainActor (Duration) async throws -> Void,
            advance: @escaping @MainActor () -> Void
        ) {
            // Duration exposes whole seconds as Int64. A finite Double can still overflow on conversion.
            guard task == nil, !paused, let delay, delay > 0, delay < TimeInterval(Int64.max) else { return }
            task = Task {
                do { try await sleep(.seconds(delay)) } catch { return }
                if !Task.isCancelled { advance() }
            }
        }

        func cancel() {
            task?.cancel()
            task = nil
        }

        func pause() {
            paused = true
            cancel()
        }

        func reset() {
            cancel()
            paused = false
        }
    }
#endif
