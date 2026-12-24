// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

import UIKit

final class TVHeading: UICollectionReusableView {
    private let title = UILabel()
    private let metadata = UILabel()
    private let synopsis = UILabel()
    private let image = UIImageView()

    override init(frame: CGRect) {
        super.init(frame: frame)
        title.font = .preferredFont(forTextStyle: .title1)
        title.accessibilityTraits = .header
        metadata.font = .preferredFont(forTextStyle: .headline)
        synopsis.font = .preferredFont(forTextStyle: .body)
        for label in [title, metadata, synopsis] {
            label.adjustsFontForContentSizeCategory = true
            label.numberOfLines = 0
        }
        let text = UIStackView(arrangedSubviews: [title, metadata, synopsis])
        text.axis = .vertical
        text.spacing = 18
        text.setCustomSpacing(32, after: metadata)
        image.contentMode = .scaleAspectFill
        image.clipsToBounds = true
        image.layer.cornerRadius = 20
        image.layer.cornerCurve = .continuous
        let stack = UIStackView(arrangedSubviews: [text, image])
        stack.alignment = .center
        stack.spacing = 74
        stack.translatesAutoresizingMaskIntoConstraints = false
        addSubview(stack)
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: trailingAnchor),
            stack.topAnchor.constraint(equalTo: topAnchor, constant: 28),
            stack.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -64),
            image.widthAnchor.constraint(equalTo: widthAnchor, multiplier: 0.50),
            image.heightAnchor.constraint(equalTo: image.widthAnchor, multiplier: 9.0 / 16),
        ])
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    func show(_ film: Film) {
        title.text = film.title
        title.accessibilityIdentifier = "preview-\(film.slotID)"
        metadata.text = "\(film.origin)  ·  \(film.minutes) min"
        synopsis.text = film.synopsis
        image.image = CinemaArt.image(film)
    }
}
