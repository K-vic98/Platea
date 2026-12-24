// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

#if canImport(UIKit)
    import UIKit

    /// Maps each rail ID to the slot nearest its snap position during layout.
    /// Replacing saved slots, moving a slot or resizing the viewport queues restoration.
    /// Ignore layout callbacks for queued rails until the target is ready to scroll.
    @MainActor
    final class GridRails {
        private(set) var positions: [String: String] = [:]
        private var waiting: Set<String> = []
        private var width: CGFloat = 0
        private var restoreScheduled = false

        // Before iOS 26, UIKit centers RTL groups using the opposite safe edge.
        static func centerInsets(for view: UICollectionView) -> UIEdgeInsets {
            let rtl = view.effectiveUserInterfaceLayoutDirection == .rightToLeft
            if #unavailable(iOS 26), rtl { return view.safeAreaInsets }
            return .zero
        }

        static func alignCenter(_ layout: NSCollectionLayoutSection, insets: UIEdgeInsets) {
            guard insets.left != insets.right else { return }
            layout.contentInsetsReference = .none
            layout.contentInsets.leading += insets.left
            layout.contentInsets.trailing += insets.right
        }

        func replace(_ values: [String: String]) {
            positions = values
            waiting = Set(values.keys)
        }

        func record(
            _ section: GridSection, at index: Int, items: [any NSCollectionLayoutVisibleItem],
            offset: CGPoint, width: CGFloat, rtl: Bool
        ) {
            guard !waiting.contains(section.id), width > 0 else { return }
            let centered = section.layout.centered
            let edge =
                rtl ? offset.x + width - section.spacing.horizontalInset : offset.x + section.spacing.horizontalInset
            let target = centered ? offset.x + width / 2 : edge
            var nearest: Int?
            var best = CGFloat.infinity
            for item in items where item.representedElementCategory == .cell {
                let path = item.indexPath
                let frame = item.frame
                guard path.section == index, section.items.indices.contains(path.item),
                    !item.isHidden, !frame.isEmpty, frame.maxX > offset.x, frame.minX < offset.x + width
                else { continue }
                let anchor = centered ? item.center.x : (rtl ? frame.maxX : frame.minX)
                let distance = abs(anchor - target)
                if distance < best {
                    nearest = path.item
                    best = distance
                }
            }
            if let nearest { positions[section.id] = section.items[nearest].slotID }
        }

        /// Keep a temporarily missing rail through a failure or a placeholder.
        func prepare(_ plan: GridSnapshot, from old: GridSnapshot) {
            for (id, slot) in positions {
                guard case .rail = plan.byID[id]?.layout else {
                    waiting.remove(id)
                    continue
                }
                guard let next = plan.position(in: id, slot: slot) else {
                    positions[id] = nil
                    waiting.remove(id)
                    continue
                }
                let previous = old.position(in: id, slot: slot)
                if previous?.section != next.section || previous?.item != next.item
                    || plan.changedLayout(for: id, from: old)
                {
                    waiting.insert(id)
                }
            }
        }

        func resize(to value: CGFloat) {
            guard value > 0, width != value else { return }
            if width > 0 { waiting.formUnion(positions.keys) }
            width = value
        }

        var hasPending: Bool { !waiting.isEmpty }

        func scheduleRestore(_ restore: @escaping @MainActor () -> Void) {
            guard hasPending, !restoreScheduled else { return }
            restoreScheduled = true
            Task { @MainActor [weak self] in
                self?.restoreScheduled = false
                restore()
            }
        }

        /// Offscreen rails stay pending. Scrolling to them now would move the entire screen.
        func restore(in view: UICollectionView, plan: GridSnapshot) {
            guard !waiting.isEmpty, view.window != nil, !view.bounds.isEmpty else { return }
            let visible = Set(view.indexPathsForVisibleItems.map(\.section))
            let edge: UICollectionView.ScrollPosition =
                view.effectiveUserInterfaceLayoutDirection == .rightToLeft ? .right : .left
            for id in waiting {
                guard let slot = positions[id], case .rail = plan.byID[id]?.layout else {
                    waiting.remove(id)
                    continue
                }
                guard let position = plan.position(in: id, slot: slot) else {
                    waiting.remove(id)
                    positions[id] = nil
                    continue
                }
                guard visible.contains(position.section), position.section < view.numberOfSections,
                    position.item < view.numberOfItems(inSection: position.section)
                else { continue }
                waiting.remove(id)
                let path = IndexPath(item: position.item, section: position.section)
                let origin = view.contentOffset
                let target: UICollectionView.ScrollPosition =
                    plan.byID[id]?.layout.centered == true ? .centeredHorizontally : edge
                view.scrollToItem(at: path, at: target, animated: false)
                // UIKit can scroll the parent vertically to reveal a partially visible rail.
                if view.contentOffset != origin { view.setContentOffset(origin, animated: false) }
            }
        }
    }
#endif
