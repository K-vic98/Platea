// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

import UIKit

final class FilmLabel: UICollectionReusableView {
    private let label = UILabel()
    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .secondarySystemBackground
        label.numberOfLines = 1
        label.adjustsFontSizeToFitWidth = true
        label.minimumScaleFactor = 0.6
        label.adjustsFontForContentSizeCategory = true
        label.translatesAutoresizingMaskIntoConstraints = false
        addSubview(label)
        NSLayoutConstraint.activate([
            label.leadingAnchor.constraint(equalTo: leadingAnchor),
            label.trailingAnchor.constraint(equalTo: trailingAnchor),
            label.centerYAnchor.constraint(equalTo: centerYAnchor),
        ])
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    func display(_ title: String, header: Bool) {
        label.font = .preferredFont(forTextStyle: header ? .title2 : .footnote)
        if header, let descriptor = label.font.fontDescriptor.withSymbolicTraits(.traitBold) {
            label.font = UIFont(descriptor: descriptor, size: 0)
        }
        label.textColor = .label
        label.accessibilityTraits = header ? .header : .staticText
        label.textAlignment = header ? .natural : .center
        label.text = title
    }
}
