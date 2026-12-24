// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

#if canImport(UIKit)
    import UIKit

    extension PlateaGrid {
        /// Keep a visible vertical item stationary on nonanimated updates while the user is at rest.
        public var preservesReadingPosition: Bool {
            get { gridView.configuration.preservesReadingPosition }
            set { gridView.configuration.preservesReadingPosition = newValue }
        }

        /// Follow the centered or leading card in each horizontal rail when sections or items move.
        public var preservesRailPositions: Bool {
            get { gridView.configuration.preservesRailPositions }
            set {
                let grid = gridView
                guard grid.configuration.preservesRailPositions != newValue else { return }
                grid.configuration.preservesRailPositions = newValue
                if !newValue { grid.rails.replace([:]) }
                grid.collectionView.collectionViewLayout.invalidateLayout()
            }
        }

        /// Centered or leading slot ID by section ID. Save these values in app state to recreate a screen.
        public var railPositions: [String: String] { gridView.rails.positions }

        /// Replace saved positions and enable restoration. Offscreen rails wait until displayed.
        public func restoreRailPositions(_ positions: [String: String]) {
            preservesRailPositions = true
            gridView.rails.replace(positions)
            gridView.scheduleRailRestore()
        }

        /// Scroll vertically to a section or a specific slot without caching an index path.
        ///
        /// Returns false for a missing placement. During an update the last accepted
        /// request is resolved again against the final screen. A removed target is ignored.
        @discardableResult
        public func scroll(toSection sectionID: String, slotID: String? = nil, animated: Bool = true) -> Bool {
            gridView.scroll(.init(section: sectionID, slot: slotID, animated: animated))
        }
    }
#endif
