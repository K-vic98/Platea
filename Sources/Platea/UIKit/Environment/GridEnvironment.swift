// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

#if canImport(UIKit)
    import UIKit

    /// Scoped inputs for a screen or reusable cell. Read settings again when UIKit posts a change.
    @MainActor
    struct GridEnvironment {
        var center = NotificationCenter.default
        var accessibility: @MainActor () -> GridAccessibility = {
            GridAccessibility(
                voiceOver: UIAccessibility.isVoiceOverRunning,
                switchControl: UIAccessibility.isSwitchControlRunning,
                reduceMotion: UIAccessibility.isReduceMotionEnabled)
        }
        var sleep: @MainActor (Duration) async throws -> Void = { try await Task.sleep(for: $0) }

        func observeScene(of view: UIView, change: @escaping @MainActor (Bool) -> Void) -> GridObservation {
            let handler: @MainActor (UIScene, Bool) -> Void = { [weak view] scene, active in
                guard scene === view?.window?.windowScene else { return }
                change(active)
            }
            #if compiler(>=6.2)
                if #available(iOS 26, tvOS 26, macCatalyst 26, visionOS 26, *) {
                    return TypedObservation(tokens: [
                        center.addObserver(for: UIScene.WillDeactivateMessage.self) { handler($0.scene, false) },
                        center.addObserver(for: UIScene.DidActivateMessage.self) { handler($0.scene, true) },
                    ])
                }
            #endif
            return SelectorObservation(center: center, scene: handler)
        }

        func observeAccessibility(
            motion: Bool = false, change: @escaping @MainActor () -> Void
        ) -> GridObservation {
            #if compiler(>=6.2)
                if #available(iOS 26, tvOS 26, macCatalyst 26, visionOS 26, *) {
                    var tokens = [
                        center.addObserver(of: UIAccessibility.self, for: .voiceOverStatusDidChange) { _ in
                            change()
                        },
                        center.addObserver(of: UIAccessibility.self, for: .switchControlStatusDidChange) { _ in
                            change()
                        },
                    ]
                    if motion {
                        tokens.append(
                            center.addObserver(of: UIAccessibility.self, for: .reduceMotionStatusDidChange) { _ in
                                change()
                            })
                    }
                    return TypedObservation(tokens: tokens)
                }
            #endif
            return SelectorObservation(center: center, motion: motion, accessibility: change)
        }
    }
#endif
