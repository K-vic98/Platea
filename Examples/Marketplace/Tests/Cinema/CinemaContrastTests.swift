// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

import Platea
import Testing
import UIKit

@testable import Marketplace

extension ShopScreenTests {
    @Test("Cinema metadata and film count meet the regular text contrast threshold in both appearances")
    func cinemaContrast() async throws {
        let scene = try #require(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let window = UIWindow(windowScene: scene)
        let cinema = CinemaController()
        let nav = UINavigationController(rootViewController: cinema)
        try await window.showForTesting(nav)
        defer { window.isHidden = true }
        let grid = try #require(cinema.view.subviews.compactMap { $0 as? PlateaGridView }.first)
        let view = grid.collectionView
        try await waitFor { grid.visibleCell(in: "featured", slotID: "rift") != nil }

        func label(in root: UIView, text: String) -> UILabel? {
            if let label = root as? UILabel, label.text == text { return label }
            for child in root.subviews {
                if let found = label(in: child, text: text) { return found }
            }
            return nil
        }

        try #require(view.numberOfSections > 1)
        let footer = "\(view.numberOfItems(inSection: 1)) films"
        view.setContentOffset(
            CGPoint(x: 0, y: max(0, view.contentSize.height - view.bounds.height + view.adjustedContentInset.bottom)),
            animated: false)
        try await waitFor { label(in: view, text: footer) != nil }
        let count = try #require(label(in: view, text: footer))
        try checkContrast(count, against: #require(count.superview?.backgroundColor))

        view.setContentOffset(CGPoint(x: 0, y: -view.adjustedContentInset.top), animated: false)
        try await waitFor { grid.visibleCell(in: "featured", slotID: "rift") != nil }
        grid.gridView.collectionView(view, performPrimaryActionForItemAt: IndexPath(item: 0, section: 0))
        try await waitFor { nav.topViewController !== cinema && nav.transitionCoordinator == nil }
        let detail = try #require(nav.topViewController?.view)
        let film = try #require(Film.films.first)
        let info = try #require(label(in: detail, text: "\(film.origin)  ·  \(film.minutes) min"))
        try checkContrast(info, against: #require(detail.backgroundColor))
    }

    // Resolve colors locally so moving the window cannot change the measured contrast.
    private func checkContrast(_ label: UILabel, against background: UIColor) throws {
        let space = try #require(CGColorSpace(name: CGColorSpace.sRGB))
        for style in [UIUserInterfaceStyle.light, .dark] {
            let traits = UITraitCollection(userInterfaceStyle: style)
            func components(_ color: UIColor) throws -> [CGFloat] {
                let rgb = color.resolvedColor(with: traits).cgColor.converted(
                    to: space, intent: .defaultIntent, options: nil)
                let values = try #require(rgb?.components)
                try #require(values.count == 4)
                return values
            }
            let fg = try components(label.textColor)
            let bg = try components(background)
            try #require(bg[3] == 1)
            func luminance(_ rgba: [CGFloat]) -> CGFloat {
                func linear(_ channel: Int) -> CGFloat {
                    let c = rgba[channel] * rgba[3] + bg[channel] * (1 - rgba[3])
                    return c <= 0.04045 ? c / 12.92 : pow((c + 0.055) / 1.055, 2.4)
                }
                return 0.2126 * linear(0) + 0.7152 * linear(1) + 0.0722 * linear(2)
            }
            let a = luminance(fg)
            let b = luminance(bg)
            let ratio = (max(a, b) + 0.05) / (min(a, b) + 0.05)
            #expect(ratio >= 4.5, "\(label.text ?? "") in \(style)")
        }
    }
}
