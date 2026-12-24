// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

#if canImport(UIKit)
    import Testing
    import UIKit
    @testable import Platea

    @MainActor
    extension PlateaControllerTests {
        @Test("Legacy rail centering preserves client padding and ignores symmetric insets")
        func legacyRailInsets() throws {
            let model = GridSection(
                id: "rail", layout: .rail(width: 112, height: 186, scrolling: .groupPagingCentered),
                items: [Poster("one")], spacing: .init(horizontalInset: 12, topInset: 4, bottomInset: 6))
            let section = try #require(model.makeLayout(in: NarrowLayout()))
            let initial = section.contentInsets
            GridRails.alignCenter(section, insets: .init(top: 0, left: 20, bottom: 0, right: 20))
            #expect(section.contentInsets == initial)
            GridRails.alignCenter(section, insets: .init(top: 40, left: 80, bottom: 20, right: 20))
            #expect(section.contentInsetsReference == .none)
            #expect(section.contentInsets.leading == 92)
            #expect(section.contentInsets.trailing == 32)
            #expect(section.contentInsets.top == 4 && section.contentInsets.bottom == 6)
        }

        @Test("A saved card that disappears from a retained rail stops waiting for restoration")
        func deleteSavedSlot() throws {
            let rails = GridRails()
            let layout = Platea.GridLayout.rail(width: 100, height: 100)
            let old = try GridSnapshot([.init(id: "row", layout: layout, items: [Poster("a"), Poster("b")])])
            let new = try GridSnapshot([.init(id: "row", layout: layout, items: [Poster("b")])])
            rails.replace(["row": "a"])
            rails.prepare(new, from: old)
            #expect(rails.positions.isEmpty)
            #expect(!rails.hasPending)
        }

        @Test("Only visible cards from the current rail can become its saved slot")
        func railLayoutCandidates() {
            let rails = GridRails()
            let row = GridSection(id: "row", layout: rail, items: [Poster("a"), Poster("b")])
            func card(_ item: Int, section: Int = 0, x: CGFloat = 16) -> RailAttributes {
                let attributes = RailAttributes(forCellWith: .init(item: item, section: section))
                attributes.frame = .init(x: x, y: 0, width: 128, height: 190)
                return attributes
            }
            let visible = card(1, x: 180)
            let hidden = card(0)
            hidden.isHidden = true
            for other in [card(2), card(0, section: 1), card(0, x: -128), hidden] {
                rails.replace([:])
                rails.record(row, at: 0, items: [other, visible], offset: .zero, width: 240, rtl: false)
                #expect(rails.positions["row"] == "b")
            }
        }

        @Test("Rail restoration waits for UIKit to expose the saved index path")
        func railAwaitingSnapshot() throws {
            let window = try testWindow(height: 450)
            let view = RailScrollProbe(frame: window.bounds, collectionViewLayout: UICollectionViewFlowLayout())
            window.addSubview(view)
            let rails = GridRails()
            let plan = try GridSnapshot([.init(id: "row", layout: rail, items: [Poster("a"), Poster("b")])])
            rails.replace(["row": "b"])
            for counts in [[], [1]] {
                view.counts = counts
                rails.restore(in: view, plan: plan)
                #expect(view.requests.isEmpty)
                #expect(rails.hasPending)
                #expect(rails.positions["row"] == "b")
            }
            view.counts = [2]
            let origin = view.contentOffset
            rails.restore(in: view, plan: plan)
            #expect(view.requests == [.init(item: 1, section: 0)])
            #expect(view.contentOffset == origin)
            #expect(!rails.hasPending)
        }
    }
#endif
