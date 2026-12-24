// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

#if canImport(UIKit)
    import Testing
    import UIKit
    @testable import Platea

    @MainActor
    extension PlateaControllerTests {
        @Test("The current scene alone can interrupt playback and dropping the observation stops delivery")
        func sceneLifetime() throws {
            let probe = GridSettingsProbe()
            let window = try testWindow(height: 400)
            let scene = try #require(window.windowScene)
            let view = UIView()
            var states: [Bool] = []
            var observation: GridObservation? = probe.environment.observeScene(of: view) { states.append($0) }
            let center = probe.center
            func notify(_ name: Notification.Name) {
                center.post(name: name, object: scene)
            }
            notify(UIScene.willDeactivateNotification)
            #expect(states.isEmpty)
            window.addSubview(view)
            notify(UIScene.willDeactivateNotification)
            notify(UIScene.didActivateNotification)
            #expect(states == [false, true])
            #if compiler(>=6.2)
                if #available(iOS 26, *) {
                    center.post(UIScene.WillDeactivateMessage(scene: scene), subject: scene)
                    center.post(UIScene.DidActivateMessage(scene: scene), subject: scene)
                    #expect(states == [false, true, false, true])
                }
            #endif
            let count = states.count
            #expect(observation != nil)
            observation = nil
            notify(UIScene.willDeactivateNotification)
            #expect(states.count == count)
        }

        @Test("Legacy observers also deliver synchronously, filter motion and release handlers")
        func selectorLifetime() throws {
            let center = NotificationCenter()
            let window = try testWindow(height: 400)
            let scene = try #require(window.windowScene)
            var activity: [Bool] = []
            var settings = 0
            var motion = 0
            var observers: [SelectorObservation] = [
                SelectorObservation(center: center) { _, active in activity.append(active) },
                SelectorObservation(center: center, motion: false) { settings += 1 },
                SelectorObservation(center: center, motion: true) { motion += 1 },
            ]
            center.post(name: UIScene.willDeactivateNotification, object: nil)
            center.post(name: UIScene.willDeactivateNotification, object: scene)
            center.post(name: UIScene.didActivateNotification, object: scene)
            center.post(name: UIAccessibility.switchControlStatusDidChangeNotification, object: nil)
            center.post(name: UIAccessibility.reduceMotionStatusDidChangeNotification, object: nil)
            #expect(activity == [false, true])
            #expect(settings == 1)
            #expect(motion == 2)
            let released = observers.map { observer in { [weak observer] in observer == nil } }
            observers.removeAll()
            #expect(released.allSatisfy { $0() })
            center.post(name: UIScene.didActivateNotification, object: scene)
            center.post(name: UIAccessibility.voiceOverStatusDidChangeNotification, object: nil)
            #expect(activity == [false, true])
            #expect(settings == 1)
            #expect(motion == 2)
        }
    }
#endif
