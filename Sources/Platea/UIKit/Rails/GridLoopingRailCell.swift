// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

#if canImport(UIKit) && !os(tvOS)
    import UIKit

    /// A horizontally repeating row with a fixed number of physical cells.
    ///
    /// Register the row as a single full-width grid item. Provide one registration
    /// for the inner cards and store the leading slot in the client if needed.
    /// Use an ordinary rail for finite content or per-card grid impression tracking.
    @MainActor
    public final class GridLoopingRailCell: UICollectionViewCell {
        /// Repetition belongs to this row only. Each neighboring row may choose a different mode.
        public enum Repetition: Equatable, Sendable {
            /// Display each item once with a real edge at both ends.
            case finite
            /// Start at the left edge. Continue to the right past the last item.
            /// Scrolling back reaches the beginning of the bounded window.
            case forward
            /// Start in the middle and repeat in either direction.
            case bidirectional
        }

        var environment = GridEnvironment()
        private var settingsObservation: GridObservation?
        private let driver = RailDriver()

        /// Resolve a live inner card by logical slot, preferring its activated copy.
        /// Use the outer controller's visibleCell to locate this row on each transition.
        public func transitionSource(for slotID: String) -> UIView? {
            driver.transitionSource(for: slotID)
        }

        /// Installs a horizontal collection with native scrolling and reuse.
        public override init(frame: CGRect) {
            super.init(frame: frame)
            contentView.addSubview(driver.view)
        }

        @available(*, unavailable)
        required init?(coder: NSCoder) { fatalError() }

        /// Show one logical set of unique slots. Repeated placements route to the original model.
        /// VoiceOver, Switch Control, a single card or an unsupported loop size use finite scrolling.
        /// A missing leading slot falls back to the first card. Scrolling reports the visible card
        /// nearest the leading inset. Capture the row or its owner weakly in stored callbacks.
        /// Supply a width in 1...1,000,000 points and valid grid spacing.
        /// Invalid geometry leaves the existing row unchanged.
        public func configure<Model: GridItemModel, Cell: UICollectionViewCell>(
            items: [Model], width: CGFloat, spacing: GridSpacing = .standard,
            repetition: Repetition = .bidirectional,
            registration: UICollectionView.CellRegistration<Cell, Model>,
            leadingSlotID: String? = nil,
            onLeadingChange: @escaping @MainActor (String) -> Void = { _ in },
            onSelect: @escaping @MainActor (Model) -> Void
        ) {
            guard (1...GridGeometry.maximum).contains(width), spacing.valid else { return }
            settingsObservation = environment.observeAccessibility { [weak self] in
                guard let self else { return }
                driver.modeChanged(requiresFiniteContent: environment.accessibility().requiresFiniteContent)
            }
            driver.requiresFiniteContent = environment.accessibility().requiresFiniteContent
            driver.configure(
                items: items, width: width, spacing: spacing, repetition: repetition, registration: registration,
                leadingSlotID: leadingSlotID, onLeadingChange: onLeadingChange, onSelect: onSelect)
            setNeedsLayout()
        }

        /// Recompute the bounded window on width changes.
        public override func layoutSubviews() {
            super.layoutSubviews()
            driver.layout(in: contentView.bounds)
        }

        /// Detach the previous row's callbacks before reuse.
        public override func prepareForReuse() {
            super.prepareForReuse()
            settingsObservation = nil
            driver.reset()
        }
    }
#endif
