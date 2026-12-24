// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

import Platea
import UIKit

final class FilmCell: UICollectionViewCell, GridTransitionSourceProviding {
    private let image = UIImageView()
    private let name = UILabel()
    private let subtitle = UILabel()
    private let shade = CAGradientLayer()
    var gridTransitionSource: UIView? { image }

    override init(frame: CGRect) {
        super.init(frame: frame)
        isAccessibilityElement = true
        accessibilityTraits = .button
        contentView.clipsToBounds = true
        contentView.layer.cornerRadius = 16
        contentView.layer.cornerCurve = .continuous
        image.contentMode = .scaleAspectFill
        image.clipsToBounds = true
        contentView.addSubview(image)
        shade.colors = [UIColor.clear.cgColor, UIColor.black.withAlphaComponent(0.88).cgColor]
        shade.locations = [0.33, 1]
        contentView.layer.addSublayer(shade)
        name.textColor = .white
        name.numberOfLines = 0
        name.adjustsFontForContentSizeCategory = true
        subtitle.textColor = .white
        subtitle.numberOfLines = 0
        subtitle.font = .preferredFont(forTextStyle: .caption1)
        subtitle.adjustsFontForContentSizeCategory = true
        let stack = UIStackView(arrangedSubviews: [name, subtitle])
        stack.axis = .vertical
        stack.spacing = 4
        stack.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 14),
            stack.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -14),
            stack.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -16),
        ])
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    override func layoutSubviews() {
        super.layoutSubviews()
        image.frame = contentView.bounds
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        shade.frame = contentView.bounds
        CATransaction.commit()
    }

    func display(_ film: Film) {
        image.image = CinemaArt.image(film)
        let featured = film.scene < 3
        name.font = .preferredFont(forTextStyle: featured ? .largeTitle : .headline)
        if featured, let descriptor = name.font.fontDescriptor.withSymbolicTraits(.traitBold) {
            name.font = UIFont(descriptor: descriptor, size: 0)
        }
        name.text = film.title
        subtitle.text = "\(film.origin)  ·  \(film.minutes) min"
        accessibilityLabel = "\(film.title), \(film.origin), \(film.minutes) minutes"
        accessibilityIdentifier = "film-\(film.slotID)"
    }
}
