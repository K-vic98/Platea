// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

import UIKit

@MainActor
final class CoffeeDetail: UIViewController {
    private let coffee: Coffee
    private let art = UIImageView()
    private var saved: Bool
    private var artworkTraits: UITraitCollection?
    var add: (@MainActor () -> Void)?
    var toggle: (@MainActor () -> Void)?

    init(coffee: Coffee, saved: Bool) {
        self.coffee = coffee
        self.saved = saved
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    override var keyCommands: [UIKeyCommand]? {
        (super.keyCommands ?? []) + [
            UIKeyCommand(title: "Close", action: #selector(closeDetail), input: "w", modifierFlags: .command)
        ]
    }

    @objc private func closeDetail() { dismiss(animated: !UIAccessibility.isReduceMotionEnabled) }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground
        navigationItem.title = coffee.roaster
        navigationItem.leftBarButtonItem = UIBarButtonItem(
            systemItem: .close,
            primaryAction: UIAction { [weak self] _ in
                self?.closeDetail()
            })
        updateFavorite()
        art.isAccessibilityElement = false
        updateImage()
        if #available(iOS 17.0, *) {
            registerForTraitChanges([UITraitUserInterfaceStyle.self]) { (screen: CoffeeDetail, _) in
                screen.updateImage()
            }
        }
        art.contentMode = .scaleAspectFit
        art.heightAnchor.constraint(equalToConstant: 300).isActive = true
        func text(_ string: String, _ style: UIFont.TextStyle, color: UIColor = .label) -> UILabel {
            let label = UILabel()
            label.font = .preferredFont(forTextStyle: style)
            label.adjustsFontForContentSizeCategory = true
            label.numberOfLines = 0
            label.text = string
            label.textColor = color
            if style == .title1 || style == .headline { label.accessibilityTraits.insert(.header) }
            return label
        }
        let name = text(coffee.name, .title1)
        let info = text(coffee.info, .subheadline, color: .secondaryLabel)
        let notes = text(coffee.notes, .body)
        let stack = UIStackView(arrangedSubviews: [
            art, name, info, text("Tasting notes", .headline), notes, text("Brew guide", .headline),
            text(coffee.recipe, .body),
        ])
        stack.setCustomSpacing(20, after: art)
        stack.setCustomSpacing(20, after: info)
        stack.setCustomSpacing(20, after: notes)
        stack.axis = .vertical
        stack.spacing = 4
        let scroll = UIScrollView()
        scroll.addSubview(stack)
        var config = UIButton.Configuration.filled()
        config.buttonSize = .large
        config.titleLineBreakMode = .byWordWrapping
        config.title = "Add to cart · \(coffee.priceLabel)"
        let buy = UIButton(
            configuration: config,
            primaryAction: UIAction { [weak self] _ in
                self?.add?()
                self?.closeDetail()
            })
        buy.accessibilityIdentifier = "add-to-cart"
        view.addSubview(scroll)
        view.addSubview(buy)
        for item in [stack, scroll, buy] { item.translatesAutoresizingMaskIntoConstraints = false }
        let safe = view.safeAreaLayoutGuide
        NSLayoutConstraint.activate([
            buy.leadingAnchor.constraint(equalTo: safe.leadingAnchor, constant: 20),
            buy.trailingAnchor.constraint(equalTo: safe.trailingAnchor, constant: -20),
            buy.bottomAnchor.constraint(equalTo: safe.bottomAnchor, constant: -12),
            buy.heightAnchor.constraint(greaterThanOrEqualToConstant: 50),
            scroll.topAnchor.constraint(equalTo: safe.topAnchor),
            scroll.leadingAnchor.constraint(equalTo: buy.leadingAnchor),
            scroll.trailingAnchor.constraint(equalTo: buy.trailingAnchor),
            scroll.bottomAnchor.constraint(equalTo: buy.topAnchor, constant: -12),
            stack.widthAnchor.constraint(equalTo: scroll.frameLayoutGuide.widthAnchor),
            stack.topAnchor.constraint(equalTo: scroll.contentLayoutGuide.topAnchor, constant: 12),
            stack.leadingAnchor.constraint(equalTo: scroll.contentLayoutGuide.leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: scroll.contentLayoutGuide.trailingAnchor),
            stack.bottomAnchor.constraint(equalTo: scroll.contentLayoutGuide.bottomAnchor, constant: -12),
        ])
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        if artworkTraits != traitCollection { updateImage() }
    }

    private func updateImage() {
        artworkTraits = traitCollection
        art.image = PackArt.image(coffee, size: .init(width: 350, height: 310), traits: traitCollection)
    }

    private func updateFavorite() {
        let button = UIBarButtonItem(
            image: UIImage(systemName: saved ? "heart.fill" : "heart"),
            primaryAction: UIAction { [weak self] _ in
                guard let self else { return }
                saved.toggle()
                toggle?()
                updateFavorite()
            })
        button.accessibilityLabel = saved ? "Remove from favorites" : "Add to favorites"
        navigationItem.rightBarButtonItem = button
    }
}
