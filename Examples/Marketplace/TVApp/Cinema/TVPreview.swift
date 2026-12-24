// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

@MainActor
final class TVPreview {
    weak var heading: TVHeading?
    private(set) var current = Film.films[0]

    func focus(_ film: Film) {
        guard current != film else { return }
        current = film
        heading?.show(film)
    }
}
