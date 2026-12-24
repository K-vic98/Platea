// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

#if canImport(UIKit)
    import UIKit

    /// A self-contained grid for embedding in an existing UIKit hierarchy.
    ///
    /// Add it like any other view and give it a size. It owns the collection and its data source.
    /// Use a separate instance for each grid. For a full screen, use ``PlateaController``.
    @MainActor
    public final class PlateaGridView: UIView, PlateaGrid, UICollectionViewDelegate {
        var environment = GridEnvironment() {
            didSet { observeSettings() }
        }
        let layouts = GridLayouts()
        let loading = GridLoading()
        #if !os(tvOS)
            var refreshBinding: GridRefresh?
        #endif
        let hints = GridPaginationHints()
        let prefetcher = GridPrefetcher()
        let rails = GridRails()
        var deferredScroll: ScrollRequest?
        var recentering = false
        var visibility: GridVisibility?
        var focusedID: CellID?
        var activatedID: CellID?

        weak var host: PlateaController?
        var appeared: Bool { window != nil && (host?.hasAppeared ?? true) }

        var renderers: [ObjectIdentifier: GridRenderer] = [:]
        private(set) var source: UICollectionViewDiffableDataSource<String, CellID>?
        private(set) var current = GridSnapshot()
        private(set) var loop: LoopWindow?
        private(set) var pending: (snapshot: GridSnapshot, animated: Bool)?
        private var inDisplayCallback = false
        private var settingsObservation: GridObservation?
        private var previousLayoutSize: CGSize?
        private var checkingLoop = false

        // Diffable can ask for the old layout while reconfiguring cells before a section removal.
        private var outgoing: GridSnapshot?
        var isUpdating: Bool { outgoing != nil || pending != nil }

        /// The grid itself, for code that also accepts a `PlateaController`.
        public var gridView: PlateaGridView { self }

        var configuration = GridConfiguration()
        private(set) lazy var managedCollectionView = UICollectionView(
            frame: .zero,
            collectionViewLayout: UICollectionViewCompositionalLayout { [weak self] index, env in
                guard let self, let id = source?.sectionIdentifier(for: index) else { return nil }
                return makeSection(id, in: env)
            }
        )

        /// Create an empty grid. A zero frame works with Auto Layout.
        public override init(frame: CGRect) {
            super.init(frame: frame)
            collectionView.frame = bounds
            collectionView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
            addSubview(collectionView)
            collectionView.delegate = self
            collectionView.prefetchDataSource = self
            observeSettings()
            // The horizontal class can change without a bounds change or another layout pass.
            if #available(iOS 17, tvOS 17, *) {
                collectionView.registerForTraitChanges([UITraitHorizontalSizeClass.self]) {
                    (view: UICollectionView, _: UITraitCollection) in
                    view.collectionViewLayout.invalidateLayout()
                }
            }
            source = .init(collectionView: collectionView) { [weak self] view, path, id in
                guard let self, let value = displayedModel(id) else { return nil }
                return renderers[id.renderer]?.dequeue(view, path, value)
            }
            source?.supplementaryViewProvider = { [weak self] view, kind, path in
                guard let self, let boundary = layouts.boundaries[kind],
                    let section = displayedSection(boundary.sectionID)
                else { return nil }
                return boundary.dequeue(view, path, section)
            }
        }

        @available(*, unavailable)
        required init?(coder: NSCoder) { fatalError() }

        private func observeSettings() {
            settingsObservation = environment.observeAccessibility(motion: true) { [weak self] in
                self?.scheduleLoopCheck()
                if self?.layouts.effects.isEmpty == false {
                    self?.collectionView.collectionViewLayout.invalidateLayout()
                }
            }
        }

        /// Start sampling on attachment. Detaching interrupts dwell time and cancels speculative work.
        public override func didMoveToWindow() {
            super.didMoveToWindow()
            updateVisibility()
            if window == nil { cancelPrefetching() }
        }

        func updateLoading() {
            loading.update(in: collectionView, empty: current.sections.isEmpty)
        }

        func didReleaseHost() {
            #if !os(tvOS)
                if refreshBinding?.isHosted == true { onRefresh(perform: nil) }
            #endif
            updateVisibility()
        }

        func updateVisibility() {
            visibility?.setVisible(appeared)
            if appeared { restoreVisibleRails() }
        }

        /// Adapt the layout to the space allocated by the host, including height-only changes.
        public override func layoutSubviews() {
            super.layoutSubviews()
            // UIKit can reuse the vertical layout when only the window height changes.
            let size = CGSize(width: railViewportWidth, height: collectionView.bounds.height)
            if preservesRailPositions { rails.resize(to: size.width) }
            let previous = previousLayoutSize
            previousLayoutSize = size
            if let previous, previous != size {
                collectionView.collectionViewLayout.invalidateLayout()
            }
            scheduleLoopCheck()
            scheduleRailRestore()
        }
    }

    extension PlateaGridView {
        func submit(_ plan: GridSnapshot, animated: Bool) throws(GridError) {
            try plan.validate(registered: Set(renderers.keys))
            try layouts.validate(plan)
            if !isUpdating, !inDisplayCallback {
                apply(plan, animated)
                return
            }
            if !isUpdating {
                Task { @MainActor [weak self] in self?.finishUpdates() }
            }
            hints.reconcile(plan, from: current)
            pending = (plan, animated)
        }

        private func apply(_ plan: GridSnapshot, _ requestedAnimation: Bool) {
            let animated = requestedAnimation && !environment.accessibility().reduceMotion
            guard let source else { return }
            let nextLoop = loopWindow(for: plan)
            let update = plan.update(from: current)
            guard update != nil || nextLoop != loop else {
                // Equality can ignore an action payload. Keep it current without reconfiguring cells.
                current = plan
                finishUpdates()
                return
            }
            outgoing = current
            let changed = update?.changedItems ?? []
            let changedIDs = Set(changed)
            let snapshot = plan.diffable(reconfiguring: changed, loop: nextLoop) { original, copy in
                changedIDs.contains(original) && source.indexPath(for: copy) != nil
            }
            loop = nextLoop
            let anchor = !animated && preservesReadingPosition ? readingPosition(in: plan) : nil
            hints.reconcile(plan, from: current)
            prefetcher.reconcile(plan, from: current, changed: changedIDs)
            if preservesRailPositions { rails.prepare(plan, from: current) }
            if let focusedID, plan.values[focusedID.original] == nil { self.focusedID = nil }
            if let activatedID, plan.values[activatedID.original] == nil { self.activatedID = nil }
            current = plan
            updateLoading()
            if update?.invalidatesLayout == true { collectionView.collectionViewLayout.invalidateLayout() }
            source.apply(snapshot, animatingDifferences: animated) { [weak self] in
                guard let self else { return }
                if let anchor { restore(anchor) }
                layouts.refreshBoundaries(in: collectionView, plan: current)
                outgoing = nil
                finishUpdates()
            }
        }

        private func finishUpdates() {
            if let (next, animate) = pending {
                pending = nil
                apply(next, animate)
                return
            }
            scheduleLoopCheck()
            restoreVisibleRails()
            guard let request = deferredScroll else { return }
            deferredScroll = nil
            scroll(request)
        }

        func notifyWillDisplay(_ id: CellID, remaining: Int) {
            guard let willDisplayItem else { return }
            let nested = inDisplayCallback
            inDisplayCallback = true
            defer { inDisplayCallback = nested }
            willDisplayItem(id.section, id.slot, remaining)
        }

        private func scheduleLoopCheck() {
            guard !isUpdating, !checkingLoop, loopWindow(for: current) != loop else { return }
            checkingLoop = true
            Task { @MainActor [weak self] in
                guard let self else { return }
                checkingLoop = false
                if !isUpdating, loopWindow(for: current) != loop { apply(current, false) }
            }
        }

        func displayedModel(_ id: CellID) -> (any GridItemModel)? {
            current.values[id.original] ?? outgoing?.values[id.original]
        }

        func displayedSection(_ id: String) -> GridSection? {
            current.byID[id] ?? outgoing?.byID[id]
        }

        func preferredPath(for id: CellID) -> IndexPath? {
            source?.indexPath(for: id) ?? source?.indexPath(for: id.original)
        }
    }
#endif
