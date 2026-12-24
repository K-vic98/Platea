// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

import UIKit

extension MarketController {
    func showCollections(animated: Bool) {
        navigationController?.pushViewController(DiscoverController(store: store), animated: animated)
    }

    func showCinema(animated: Bool) {
        let cinema = CinemaController()
        cinema.hidesBottomBarWhenPushed = true
        navigationController?.pushViewController(cinema, animated: animated && !UIAccessibility.isReduceMotionEnabled)
    }

    func showDetail(_ coffee: Coffee) {
        search.searchBar.searchTextField.resignFirstResponder()
        let detail = CoffeeDetail(coffee: coffee, saved: market.favorites.contains(coffee.id))
        detail.toggle = { [weak self] in
            self?.market.toggleFavorite(coffee.id)
            self?.render()
        }
        detail.add = { [weak self] in self?.adjust(coffee, by: 1) }
        let nav = UINavigationController(rootViewController: detail)
        nav.sheetPresentationController?.prefersGrabberVisible = true
        present(nav, animated: true)
    }

    func confirm() {
        let alert = UIAlertController(
            title: "Demo checkout · \(Coffee.dollars(market.total))",
            message: "This is a demo. No payment will be taken and nothing will be shipped.", preferredStyle: .alert)
        alert.addAction(.init(title: "Cancel", style: .cancel))
        alert.addAction(
            .init(title: "Complete demo", style: .default) { [weak self] _ in
                self?.store.complete()
                self?.render()
                self?.resetShop()
            })
        present(alert, animated: true)
    }
}
