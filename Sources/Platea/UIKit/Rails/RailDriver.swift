// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

#if canImport(UIKit) && !os(tvOS)
    import UIKit

    @MainActor
    final class RailDriver: NSObject, UICollectionViewDataSource, UICollectionViewDelegate {
        var requiresFiniteContent = false
        private let flow = UICollectionViewFlowLayout()
        let view: UICollectionView
        private var slots: [String] = []
        private var loop: LoopWindow?
        private var activated: Int?
        private var leading: String?
        private var repetition: GridLoopingRailCell.Repetition = .finite
        private var cardWidth: CGFloat = 1
        private var spacing = GridSpacing.standard
        private var recentering = false
        private var dirty = true
        private var make: ((UICollectionView, IndexPath, Int) -> UICollectionViewCell)?
        private var selected: ((Int) -> Void)?
        private var changed: ((String) -> Void)?
        private var stride: CGFloat { cardWidth + spacing.itemGap }
        private var physicalCount: Int { loop?.capacity ?? slots.count }

        override init() {
            flow.scrollDirection = .horizontal
            flow.minimumInteritemSpacing = 0
            view = UICollectionView(frame: .zero, collectionViewLayout: flow)
            super.init()
            view.backgroundColor = .clear
            view.contentInsetAdjustmentBehavior = .never
            view.showsHorizontalScrollIndicator = false
            view.delegate = self
            view.dataSource = self
        }

        func reset() {
            dirty = true
            selected = nil
            changed = nil
            make = nil
            slots = []
            activated = nil
            loop = nil
            leading = nil
            view.reloadData()
        }

        func configure<Model: GridItemModel, Cell: UICollectionViewCell>(
            items: [Model], width: CGFloat, spacing: GridSpacing, repetition: GridLoopingRailCell.Repetition,
            registration: UICollectionView.CellRegistration<Cell, Model>,
            leadingSlotID: String?, onLeadingChange: @escaping @MainActor (String) -> Void,
            onSelect: @escaping @MainActor (Model) -> Void
        ) {
            dirty = true
            activated = nil
            slots = items.map(\.slotID)
            leading = leadingSlotID ?? leading
            cardWidth = width
            self.spacing = spacing
            self.repetition = repetition
            changed = onLeadingChange
            selected = { onSelect(items[$0]) }
            make = { view, path, index in
                view.dequeueConfiguredReusableCell(using: registration, for: path, item: items[index])
            }
            layout(in: view.frame)
        }

        func modeChanged(requiresFiniteContent: Bool) {
            guard self.requiresFiniteContent != requiresFiniteContent else { return }
            self.requiresFiniteContent = requiresFiniteContent
            dirty = true
            layout(in: view.frame)
        }

        func layout(in frame: CGRect) {
            guard frame.width > 0, frame.height > 0, dirty || frame != view.frame else { return }
            dirty = true
            view.frame = frame
            flow.itemSize = CGSize(width: cardWidth, height: frame.height)
            flow.minimumLineSpacing = spacing.itemGap
            flow.sectionInset = UIEdgeInsets(
                top: 0, left: spacing.horizontalInset, bottom: 0, right: spacing.horizontalInset)
            loop =
                repetition == .finite || requiresFiniteContent
                ? nil
                : LoopWindow(count: slots.count, lanes: 1, stride: stride, viewport: frame.width)
            view.reloadData()
            view.layoutIfNeeded()
            let index = leading.flatMap { slots.firstIndex(of: $0) } ?? 0
            let origin =
                loop.map { repetition == .bidirectional && index < $0.margin ? $0.period + index : index } ?? index
            let start = CGFloat(origin) * stride
            let upper = max(0, view.contentSize.width - frame.width)
            view.contentOffset = CGPoint(x: min(upper, start), y: 0)
            dirty = false
            scrollViewDidScroll(view)
        }

        func collectionView(_ view: UICollectionView, numberOfItemsInSection section: Int) -> Int {
            physicalCount
        }

        func collectionView(_ view: UICollectionView, cellForItemAt path: IndexPath) -> UICollectionViewCell {
            guard let make else { preconditionFailure("A rail must be configured before displaying an item") }
            return make(view, path, loop?.logicalIndex(path.item) ?? path.item)
        }

        func collectionView(_ view: UICollectionView, didSelectItemAt path: IndexPath) {
            view.deselectItem(at: path, animated: false)
        }

        func collectionView(_ view: UICollectionView, performPrimaryActionForItemAt path: IndexPath) {
            guard !dirty, path.section == 0, (0..<physicalCount).contains(path.item) else { return }
            let index = loop?.logicalIndex(path.item) ?? path.item
            activated = path.item
            selected?(index)
        }

        func transitionSource(for slotID: String) -> UIView? {
            guard !dirty else { return nil }
            return view.transitionCell { path in
                let index = loop?.logicalIndex(path.item) ?? path.item
                guard slots.indices.contains(index), slots[index] == slotID else { return nil }
                return activated == path.item
            }?.resolvedTransitionSource
        }

        func scrollViewDidScroll(_ scroll: UIScrollView) {
            guard !dirty, !recentering, !slots.isEmpty else { return }
            let x = scroll.contentOffset.x
            guard x.isFinite else { return }
            if let loop {
                let shift = loop.shift(at: x, stride: stride, bidirectional: repetition == .bidirectional)
                if shift != 0 {
                    recentering = true
                    defer { recentering = false }
                    scroll.bounds.origin.x += shift
                }
            }
            updateLeadingSlot(in: scroll.bounds)
        }

        private func updateLeadingSlot(in bounds: CGRect) {
            // Rounding alone can select a card entirely outside a narrow viewport.
            let inset = spacing.horizontalInset
            let first = max(0, floor((bounds.minX - inset - cardWidth) / stride) + 1)
            let last = min(CGFloat(physicalCount - 1), ceil((bounds.maxX - inset) / stride) - 1)
            guard first <= last else { return }
            let nearest = (bounds.minX / stride).rounded()
            let index = Int(max(first, min(last, nearest)))
            let slot = slots[loop?.logicalIndex(index) ?? index]
            guard leading != slot else { return }
            leading = slot
            changed?(slot)
        }
    }
#endif
