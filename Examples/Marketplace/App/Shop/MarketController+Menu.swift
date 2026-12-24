// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

import UIKit

extension MarketController {
    func updateMenu() {
        navigationItem.title = market.selection == .all ? "Beans" : market.selection.rawValue
        let filters = Selection.allCases.map { selection in
            UIAction(title: selection.rawValue, state: market.selection == selection ? .on : .off) { [weak self] _ in
                self?.market.selection = selection
                self?.updateMenu()
                self?.restart()
            }
        }
        let filter = UIBarButtonItem(
            image: UIImage(
                systemName: market.selection == .all
                    ? "line.3.horizontal.decrease.circle" : "line.3.horizontal.decrease.circle.fill"),
            menu: UIMenu(title: "Filter", children: filters))
        filter.accessibilityLabel = "Filter coffee"
        let choices = Market.Order.allCases.map { order in
            UIAction(title: order.rawValue, state: market.order == order ? .on : .off) { [weak self] _ in
                self?.market.order = order
                self?.updateMenu()
                self?.restart()
            }
        }
        let modes = [false, true].map { list in
            UIAction(
                title: list ? "List" : "Grid", image: UIImage(systemName: list ? "list.bullet" : "square.grid.2x2"),
                state: list == listMode ? .on : .off
            ) { [weak self] _ in
                self?.setListMode(list)
            }
        }
        let shelf = UIAction(title: market.shelfUpdated ? "Restore shelf" : "Update shelf") { [weak self] _ in
            self?.updateShelf()
        }
        let skeleton = UIAction(title: "Preview skeleton", image: UIImage(systemName: "rectangle.dashed")) {
            [weak self] _ in
            self?.previewSkeleton()
        }
        let failure = UIAction(title: "Simulate a loading error", image: UIImage(systemName: "wifi.slash")) {
            [weak self] _ in
            self?.restart(fail: true)
        }
        let discover = UIAction(title: "Discover collections", image: UIImage(systemName: "rectangle.split.3x1")) {
            [weak self] _ in
            self?.showCollections(animated: true)
        }
        let cinema = UIAction(title: "Cinema", image: UIImage(systemName: "film")) { [weak self] _ in
            self?.showCinema(animated: true)
        }
        let repeatCatalog = UIAction(
            title: "Repeat catalog", image: UIImage(systemName: "repeat"),
            state: repeatsCatalog ? .on : .off
        ) { [weak self] _ in self?.toggleCatalogRepeat() }
        let viewMenu = UIBarButtonItem(
            image: UIImage(systemName: "ellipsis.circle"),
            menu: UIMenu(children: [
                UIMenu(options: .displayInline, children: modes),
                UIMenu(title: "Sort by", options: .displayInline, children: choices),
                UIMenu(title: "Demo", children: [discover, cinema, repeatCatalog, skeleton, failure]),
            ]))
        viewMenu.accessibilityLabel = "View and sort"
        navigationItem.leftBarButtonItem = UIBarButtonItem(primaryAction: shelf)
        navigationItem.leftBarButtonItem?.isEnabled = market.canUpdateShelf
        navigationItem.rightBarButtonItems = [viewMenu, filter]
    }
}
