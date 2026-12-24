// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

#if canImport(UIKit)
    import Testing
    import UIKit
    @testable import Platea

    @MainActor
    extension PlateaControllerTests {
        @Test("Unsupported widths and gaps leave the existing rail selectable")
        func invalidRailSize() throws {
            let row = GridLoopingRailCell(frame: CGRect(x: 0, y: 0, width: 350, height: 140))
            let registration = UICollectionView.CellRegistration<UICollectionViewCell, Poster> { _, _, _ in }
            var selected = ""
            func show(_ id: String, width: CGFloat, spacing: GridSpacing) {
                row.configure(
                    items: [Poster(id)], width: width, spacing: spacing, registration: registration
                ) { selected = $0.slotID }
                row.layoutIfNeeded()
            }
            show("first", width: 100, spacing: .zero)
            show("zero", width: 0, spacing: .zero)
            show("negative", width: 100, spacing: .init(itemGap: -100))
            show("width", width: .greatestFiniteMagnitude, spacing: .zero)
            show("spacing", width: 100, spacing: .init(itemGap: .greatestFiniteMagnitude))
            let rail = try #require(row.contentView.subviews.compactMap { $0 as? UICollectionView }.first)
            rail.delegate?.collectionView?(rail, performPrimaryActionForItemAt: .init(item: 0, section: 0))
            #expect(selected == "first")
        }

        @Test("A forward rail starts at zero and repeats only on the right, independently of neighboring rows")
        func forwardOnly() throws {
            let cards = (0..<7).map { Poster(String($0)) }
            let registration = UICollectionView.CellRegistration<UICollectionViewCell, Poster> { cell, _, item in
                cell.accessibilityLabel = item.slotID
            }
            let left = GridLoopingRailCell(frame: CGRect(x: 0, y: 0, width: 350, height: 140))
            let right = GridLoopingRailCell(frame: left.frame)
            func configure(_ cell: GridLoopingRailCell, _ mode: GridLoopingRailCell.Repetition) throws
                -> UICollectionView
            {
                cell.configure(
                    items: cards, width: 100, spacing: .zero, repetition: mode,
                    registration: registration, leadingSlotID: "0"
                ) { _ in }
                cell.layoutIfNeeded()
                return try #require(cell.contentView.subviews.compactMap { $0 as? UICollectionView }.first)
            }
            #expect(left.transitionSource(for: "0") == nil)
            let forward = try configure(left, .forward)
            #expect(left.transitionSource(for: "5") == nil)
            let card = try #require(forward.cellForItem(at: .init(item: 1, section: 0)))
            #expect(left.transitionSource(for: "1") === card)
            forward.delegate?.collectionView?(forward, performPrimaryActionForItemAt: .init(item: 1, section: 0))
            #expect(left.transitionSource(for: "1") === card)
            let finite = try configure(right, .finite)
            #expect(right.transitionSource(for: "1") === finite.cellForItem(at: .init(item: 1, section: 0)))
            #expect(forward.contentOffset.x == 0)
            forward.contentOffset.x = 41
            #expect(forward.contentOffset.x == 41)
            let total = forward.numberOfItems(inSection: 0)
            #expect(total > 7)
            let end = CGFloat(total - 5) * 100 + 11
            forward.contentOffset.x = end
            let moved = end - forward.contentOffset.x
            #expect(moved > 0 && moved.truncatingRemainder(dividingBy: 700) == 0)
            #expect(finite.numberOfItems(inSection: 0) == 7)
            #expect(finite.contentOffset.x == 0)
            forward.contentOffset.x = 0
            #expect(forward.contentOffset.x == 0)
            let bidirectional = try configure(left, .bidirectional)
            #expect(bidirectional.contentOffset.x > 0)
            let plain = try configure(left, .finite)
            #expect(plain.numberOfItems(inSection: 0) == 7)
        }

        @Test("Horizontal wrapping preserves the fractional offset, model and capacity on both edges")
        func loopingRail() throws {
            let rail = GridLoopingRailCell(frame: CGRect(x: 0, y: 0, width: 350, height: 140))
            let cards = (0..<7).map { Poster(String($0)) }
            let registration = UICollectionView.CellRegistration<UICollectionViewCell, Poster> { cell, _, item in
                cell.accessibilityLabel = item.slotID
            }
            var selected = ""
            var leading: [String] = []
            rail.configure(
                items: cards, width: 100, spacing: .zero, registration: registration,
                onLeadingChange: { leading.append($0) }, onSelect: { selected = $0.slotID })
            rail.layoutIfNeeded()
            let view = try #require(rail.contentView.subviews.compactMap { $0 as? UICollectionView }.first)
            let count = view.numberOfItems(inSection: 0)
            #expect(count > cards.count)
            view.contentOffset.x = 140.25
            #expect(view.contentOffset.x > 300)
            #expect(abs(view.contentOffset.x.truncatingRemainder(dividingBy: 700) - 140.25) < 0.6)
            #expect(leading == ["0", "1"])
            let before = CGFloat(count - 5) * 100 + 11
            view.contentOffset.x = before
            #expect(view.contentOffset.x < before)
            #expect(leading == ["0", "1", String((count - 5) % cards.count)])
            #expect(view.numberOfItems(inSection: 0) == count)
            view.delegate?.collectionView?(view, performPrimaryActionForItemAt: .init(item: 10, section: 0))
            #expect(selected == "3")
            rail.prepareForReuse()
            rail.configure(items: [cards[0]], width: 100, registration: registration) { _ in }
            rail.layoutIfNeeded()
            #expect(view.numberOfItems(inSection: 0) == 1)
        }

        @Test("Preparing a rail for reuse releases both client callbacks")
        func railCallbackLifetime() {
            let row = GridLoopingRailCell(frame: CGRect(x: 0, y: 0, width: 240, height: 100))
            let registration = UICollectionView.CellRegistration<UICollectionViewCell, Poster> { _, _, _ in }
            var receiver: UILabel? = UILabel()
            let released = { [weak receiver] in receiver == nil }
            row.configure(
                items: [Poster("a"), Poster("b")], width: 100, registration: registration,
                onLeadingChange: { [receiver] slot in receiver?.text = slot },
                onSelect: { [receiver] item in receiver?.text = item.title })
            receiver = nil
            #expect(!released())
            row.prepareForReuse()
            #expect(released())
        }

        @Test("Switch Control removes only the extra copies in each rail and ignores stale activations")
        func railSettings() throws {
            let probe = GridSettingsProbe()
            let row = GridLoopingRailCell(frame: CGRect(x: 0, y: 0, width: 260, height: 110))
            row.environment = probe.environment
            let cards = (0..<6).map { Poster(String($0)) }
            let registration = UICollectionView.CellRegistration<UICollectionViewCell, Poster> { _, _, _ in }
            var activations: [String] = []
            row.configure(items: cards, width: 100, spacing: .zero, registration: registration) { item in
                activations.append(item.slotID)
            }
            row.layoutIfNeeded()
            let view = try #require(row.contentView.subviews.compactMap { $0 as? UICollectionView }.first)
            #expect(view.numberOfItems(inSection: 0) > cards.count)
            probe.settings.switchControl = true
            probe.send(UIAccessibility.switchControlStatusDidChangeNotification)
            #expect(view.numberOfItems(inSection: 0) == cards.count)
            probe.settings.voiceOver = true
            probe.send(UIAccessibility.voiceOverStatusDidChangeNotification)
            probe.settings.voiceOver = false
            probe.send(UIAccessibility.voiceOverStatusDidChangeNotification)
            #expect(view.numberOfItems(inSection: 0) == cards.count)
            let path = IndexPath(item: 2, section: 0)
            view.selectItem(at: path, animated: false, scrollPosition: [])
            view.delegate?.collectionView?(view, didSelectItemAt: path)
            #expect(view.indexPathsForSelectedItems?.isEmpty == true)
            view.delegate?.collectionView?(view, performPrimaryActionForItemAt: .init(item: 15, section: 0))
            #expect(activations.isEmpty)
            view.delegate?.collectionView?(view, performPrimaryActionForItemAt: path)
            #expect(activations == ["2"])
            probe.settings.switchControl = false
            probe.send(UIAccessibility.switchControlStatusDidChangeNotification)
            #expect(view.numberOfItems(inSection: 0) > cards.count)
            row.prepareForReuse()
            probe.send(UIAccessibility.switchControlStatusDidChangeNotification)
            #expect(view.numberOfItems(inSection: 0) == 0)
        }
    }
#endif
