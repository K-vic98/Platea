// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

import Platea
import TVUIKit
import UIKit

@MainActor
enum TVCinema {
    static func configure(_ grid: PlateaController) throws {
        try grid.registerLayout("tv.media") { _ in .orthogonalLayoutSectionForMediaItems() }
        let preview = TVPreview()
        try grid.registerBoundary(.header, in: "films", view: TVHeading.self, height: .estimated(580)) { heading, _ in
            preview.heading = heading
            heading.show(preview.current)
        }
        try grid.register(Film.self, cell: UICollectionViewCell.self) { cell, film in
            var media = TVMediaItemContentConfiguration.wideCell()
            media.image = CinemaArt.image(film)
            media.text = film.title
            media.secondaryText = "\(film.origin)  ·  \(film.minutes) min"
            cell.contentConfiguration = media
            cell.configurationUpdateHandler = { _, state in
                if state.isFocused { preview.focus(film) }
            }
            cell.setNeedsUpdateConfiguration()
            cell.isAccessibilityElement = true
            cell.accessibilityLabel = "\(film.title), \(film.origin), \(film.minutes) minutes"
            cell.accessibilityTraits = .button
            cell.accessibilityIdentifier = "film-\(film.slotID)"
        } onSelect: { [weak grid] selection in
            let film = selection.model
            let detail = UIAlertController(title: film.title, message: film.synopsis, preferredStyle: .alert)
            detail.addAction(UIAlertAction(title: "Done", style: .cancel))
            grid?.present(detail, animated: !UIAccessibility.isReduceMotionEnabled)
        }
        try grid.render([GridSection(id: "films", layout: .custom("tv.media"), items: Film.films)])
    }
}
