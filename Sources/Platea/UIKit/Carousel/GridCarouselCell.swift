// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

#if canImport(UIKit) && !os(tvOS)
    import UIKit

    /// A looping horizontal carousel. Include room for overlay controls in the page size.
    @MainActor
    public final class GridCarouselCell: UICollectionViewCell, UICollectionViewDataSource, UICollectionViewDelegate {
        var environment = GridEnvironment()
        private var sceneObservation: GridObservation?
        private var settingsObservation: GridObservation?
        private let timer = CarouselTimer()
        private let layout = UICollectionViewFlowLayout()
        private let pages: UICollectionView
        private var pageSize: CGSize = .zero
        private var top: CGFloat = 0
        private var adjacentAlpha: CGFloat = 1
        private var row = CarouselPages(count: 0, voiceOver: false, switchControl: false)
        private var count: Int { row.count }
        private var index = 0
        private var activated: Int?
        private var visible = false
        private var active = false
        private var moving = false
        private var needsCenter = true
        private var provider = CarouselPageProvider()
        private(set) weak var focusedPage: GridCarouselPage?
        private var step: CGFloat { layout.itemSize.width + layout.minimumLineSpacing }
        private func pageOrder(count: Int) -> CarouselPages {
            let settings = environment.accessibility()
            return CarouselPages(count: count, voiceOver: settings.voiceOver, switchControl: settings.switchControl)
        }

        /// Creates a carousel containing a single horizontal collection.
        public override init(frame: CGRect) {
            pages = UICollectionView(frame: .zero, collectionViewLayout: layout)
            super.init(frame: frame)
            layout.scrollDirection = .horizontal
            layout.minimumLineSpacing = 8
            layout.minimumInteritemSpacing = 0
            pages.backgroundColor = .clear
            pages.contentInsetAdjustmentBehavior = .never
            pages.showsHorizontalScrollIndicator = false
            pages.decelerationRate = .fast
            pages.dataSource = self
            pages.delegate = self
            contentView.addSubview(pages)
        }

        @available(*, unavailable)
        required init?(coder: NSCoder) { fatalError() }

        /// Install zero or more pages and reset to the first one.
        ///
        /// Use built-in grid dimensions for page size and total height including the top inset.
        /// Invalid geometry leaves the current configuration unchanged. Supply a count in `0...(Int.max / 5)`.
        /// Nonpositive or out-of-range delays leave paging under manual control.
        /// The client owns preview playback. Selection reports the original index, even while looping.
        public func configure<Page: GridCarouselPage>(
            page: Page.Type, count: Int, pageSize: CGSize, top: CGFloat = 0,
            autoAdvance: TimeInterval? = nil, adjacentAlpha: CGFloat = 1,
            configure: @escaping @MainActor (Page, Int) -> Void,
            onSelect: @escaping @MainActor (Int) -> Void
        ) {
            guard GridGeometry.dimension.contains(pageSize.width), GridGeometry.dimension.contains(pageSize.height),
                GridGeometry.dimension.contains(top + pageSize.height)
            else { return }
            suspend()
            sceneObservation = environment.observeScene(of: self) { [weak self] active in self?.setActive(active) }
            settingsObservation = environment.observeAccessibility(motion: true) { [weak self] in
                self?.accessibilityChanged()
            }
            row = pageOrder(count: count)
            self.top = top
            self.pageSize = pageSize
            self.adjacentAlpha = adjacentAlpha
            timer.delay = autoAdvance
            activated = nil
            provider.register(page, configure: configure, onSelect: onSelect)
            index = row.position(for: 0)
            needsCenter = true
            pages.isScrollEnabled = count > 1
            pages.reloadData()
            setNeedsLayout()
        }

        /// Measures the page and its top inset.
        public override func preferredLayoutAttributesFitting(_ attributes: UICollectionViewLayoutAttributes)
            -> UICollectionViewLayoutAttributes
        {
            attributes.size.height = top + pageSize.height
            return attributes
        }

        /// Centers the logical page after a resize.
        public override func layoutSubviews() {
            super.layoutSubviews()
            guard bounds.width > 0, pageSize.height > 0 else { return }
            let size = CGSize(width: min(pageSize.width, bounds.width), height: pageSize.height)
            let inset = (bounds.width - size.width) / 2
            if layout.itemSize != size || layout.sectionInset.left != inset {
                layout.itemSize = size
                layout.sectionInset = .init(top: 0, left: inset, bottom: 0, right: inset)
                needsCenter = true
            }
            pages.frame = CGRect(x: 0, y: top, width: bounds.width, height: size.height)
            if needsCenter {
                needsCenter = false
                pages.layoutIfNeeded()
                pages.contentOffset = CGPoint(x: CGFloat(index) * step, y: 0)
            }
            if !moving { resume() }
        }

        /// Follows the activation state of the carousel’s own scene.
        public override func didMoveToWindow() {
            super.didMoveToWindow()
            setActive(window?.windowScene?.activationState == .foregroundActive)
        }

        func setVisible(_ value: Bool) {
            visible = value
            if value { setNeedsLayout() } else { suspend() }
        }

        /// Releases page factories, handlers and the focused page before reuse.
        public override func prepareForReuse() {
            super.prepareForReuse()
            setVisible(false)
            sceneObservation = nil
            settingsObservation = nil
            provider.reset()
            row = pageOrder(count: 0)
        }

        func pauseTimer() { timer.pause() }

        private func unfocus() {
            timer.reset()
            let previous = focusedPage
            focusedPage = nil
            previous?.focusDidChange(false)
        }

        private func setActive(_ value: Bool) {
            active = value
            if active { setNeedsLayout() } else { suspend() }
        }

        private func suspend() {
            unfocus()
            moving = false
            needsCenter = true
        }

        private func resume() {
            guard active, visible, window != nil, count > 0, !moving else { return }
            guard !needsCenter else {
                setNeedsLayout()
                return
            }
            pages.layoutIfNeeded()
            let path = IndexPath(item: index, section: 0)
            guard let page = pages.cellForItem(at: path) as? GridCarouselPage, focusedPage !== page else { return }
            unfocus()
            focusedPage = page
            page.focusDidChange(true)
            scheduleTimer()
        }

        private func scheduleTimer() {
            guard focusedPage != nil, canAutoAdvance else { return }
            timer.schedule(sleep: environment.sleep) { [weak self] in
                guard let self, canAutoAdvance else { return }
                advance()
            }
        }

        private var canAutoAdvance: Bool {
            row.looping && !environment.accessibility().reduceMotion
        }

        private func accessibilityChanged() {
            let order = pageOrder(count: count)
            guard order != row else {
                if canAutoAdvance { scheduleTimer() } else { timer.cancel() }
                return
            }
            suspend()
            row = order
            index = row.position(for: index)
            pages.reloadData()
            setNeedsLayout()
        }

        func advance() {
            guard count > 1, index + 1 < row.total, focusedPage != nil, !moving else { return }
            moving = true
            unfocus()
            let animated = !environment.accessibility().reduceMotion
            pages.setContentOffset(CGPoint(x: CGFloat(index + 1) * step, y: 0), animated: animated)
            if !animated { settle() }
        }

        private func settle() {
            guard count > 0 else { return }
            moving = false
            // A late scroll callback can still carry the previous row's offset until layout recenters it.
            if !needsCenter {
                index = row.settled(at: Int((pages.contentOffset.x / step).rounded()))
                pages.contentOffset = CGPoint(x: CGFloat(index) * step, y: 0)
            }
            resume()
        }

        /// Returns the physical page count for the active accessibility mode.
        public func collectionView(_ view: UICollectionView, numberOfItemsInSection section: Int) -> Int { row.total }

        /// Configures the logical page represented at this physical position.
        public func collectionView(_ view: UICollectionView, cellForItemAt path: IndexPath) -> UICollectionViewCell {
            let makePage = provider.makePage
            guard count > 0, let makePage else { preconditionFailure("Configure the carousel before displaying it") }
            let page = makePage(view, path, path.item % count)
            page.carousel = self
            page.alpha = path.item == index ? 1 : adjacentAlpha
            return page
        }

        /// Clears selection when the highlight follows focus.
        public func collectionView(_ view: UICollectionView, didSelectItemAt path: IndexPath) {
            view.deselectItem(at: path, animated: false)
        }

        /// Reports the activated logical page exactly once.
        public func collectionView(_ view: UICollectionView, performPrimaryActionForItemAt path: IndexPath) {
            guard path.section == 0, (0..<row.total).contains(path.item) else { return }
            activated = path.item
            provider.select?(path.item % count)
        }

        /// Resolve a live page for a logical index. Map stable model IDs to the current index in the app.
        public func transitionSource(at page: Int) -> UIView? {
            guard provider.makePage != nil, (0..<count).contains(page) else { return nil }
            return pages.transitionCell { path in
                guard path.item % count == page else { return nil }
                return activated == path.item
            }?.resolvedTransitionSource
        }

        /// Adjusts neighboring page opacity during movement.
        public func scrollViewDidScroll(_ scrollView: UIScrollView) {
            guard adjacentAlpha != 1 else { return }
            for page in pages.visibleCells {
                let distance = min(1, abs(page.center.x - pages.bounds.midX) / step)
                page.alpha = 1 - distance * (1 - adjacentAlpha)
            }
        }

        /// Pauses the focused page during a manual drag.
        public func scrollViewWillBeginDragging(_ scrollView: UIScrollView) {
            moving = true
            unfocus()
        }

        /// Snaps the projected offset to a page boundary.
        public func scrollViewWillEndDragging(
            _ scrollView: UIScrollView, withVelocity velocity: CGPoint,
            targetContentOffset target: UnsafeMutablePointer<CGPoint>
        ) {
            let proposed = (target.pointee.x / step).rounded()
            let next = abs(velocity.x) > 0.25 ? CGFloat(index) + (velocity.x > 0 ? 1 : -1) : proposed
            target.pointee.x = max(0, min(CGFloat(row.total - 1), next)) * step
        }

        /// Restores focus immediately if the drag has no deceleration.
        public func scrollViewDidEndDragging(_ scrollView: UIScrollView, willDecelerate decelerate: Bool) {
            if !decelerate { settle() }
        }

        /// Settles the centered page after deceleration.
        public func scrollViewDidEndDecelerating(_ scrollView: UIScrollView) { settle() }
        /// Resumes the focused page after an animated advance.
        public func scrollViewDidEndScrollingAnimation(_ scrollView: UIScrollView) { settle() }
    }
#endif
