// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

import UIKit

final class FilmDetail: UIViewController {
    private let film: Film

    init(_ film: Film) {
        self.film = film
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground
        navigationItem.largeTitleDisplayMode = .never
        let scroll = UIScrollView(frame: view.bounds)
        scroll.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        view.addSubview(scroll)
        let art = UIImageView(image: CinemaArt.image(film))
        art.contentMode = .scaleAspectFill
        art.clipsToBounds = true
        art.layer.cornerRadius = 16
        art.layer.cornerCurve = .continuous
        art.heightAnchor.constraint(equalTo: art.widthAnchor, multiplier: 0.75).isActive = true
        func text(_ value: String, _ style: UIFont.TextStyle) -> UILabel {
            let label = UILabel()
            label.numberOfLines = 0
            label.text = value
            label.font = .preferredFont(forTextStyle: style)
            label.adjustsFontForContentSizeCategory = true
            return label
        }
        let name = text(film.title, .largeTitle)
        name.accessibilityIdentifier = "detail-\(film.slotID)"
        name.accessibilityTraits.insert(.header)
        let info = text("\(film.origin)  ·  \(film.minutes) min", .subheadline)
        let stack = UIStackView(arrangedSubviews: [art, name, info, text(film.synopsis, .body)])
        stack.axis = .vertical
        stack.spacing = 12
        stack.translatesAutoresizingMaskIntoConstraints = false
        scroll.addSubview(stack)
        let guide = scroll.contentLayoutGuide
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: guide.topAnchor, constant: 16),
            stack.bottomAnchor.constraint(equalTo: guide.bottomAnchor, constant: -24),
            stack.leadingAnchor.constraint(equalTo: guide.leadingAnchor, constant: 20),
            stack.trailingAnchor.constraint(equalTo: guide.trailingAnchor, constant: -20),
            stack.widthAnchor.constraint(equalTo: scroll.frameLayoutGuide.widthAnchor, constant: -40),
        ])
    }
}
