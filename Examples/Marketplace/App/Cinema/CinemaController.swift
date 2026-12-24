// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

import Platea
import UIKit

@MainActor
final class CinemaController: UIViewController {
    private let grid = PlateaGridView()
    private var cardWidth: CGFloat = 0
    private var largeText = false
    private var restoresTabBar = false

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Cinema"
        navigationItem.backButtonDisplayMode = .minimal
        grid.preservesRailPositions = true
        #if DEBUG
            if let slot = ProcessInfo.processInfo.environment["BEANS_RESTORE_FILM"] {
                grid.restoreRailPositions(["featured": slot])
            }
        #endif
        grid.collectionView.backgroundColor = .systemBackground
        grid.frame = view.bounds
        grid.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        view.addSubview(grid)
        setContentScrollView(grid.collectionView)
        do {
            try grid.register(Film.self, cell: FilmCell.self) { cell, film in
                cell.display(film)
            } onSelect: { [weak self] selection in
                self?.showDetail(selection.model, in: selection.sectionID)
            }
            try CinemaLayout.register(in: grid)
        } catch { preconditionFailure("Cinema registration failed \(error)") }
    }

    // On iPad the tab bar can move to the top, outside hidesBottomBarWhenPushed.
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        if #available(iOS 18, *), traitCollection.userInterfaceIdiom == .pad,
            let tabs = tabBarController, !tabs.isTabBarHidden
        {
            restoresTabBar = true
            tabs.setTabBarHidden(true, animated: animated)
        }
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        if #available(iOS 18, *), isMovingFromParent, restoresTabBar {
            restoresTabBar = false
            tabBarController?.setTabBarHidden(false, animated: animated)
        }
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        let width = min(640, floor(view.safeAreaLayoutGuide.layoutFrame.width * 0.84))
        let accessibility = traitCollection.preferredContentSizeCategory.isAccessibilityCategory
        guard width > 0, width != cardWidth || accessibility != largeText else { return }
        cardWidth = width
        largeText = accessibility
        do {
            try grid.render(CinemaLayout.sections(width: width, largeText: largeText))
        } catch { preconditionFailure("Invalid local screenings \(error)") }
    }

    private func showDetail(_ film: Film, in section: String) {
        let detail = FilmDetail(film)
        let animated = !UIAccessibility.isReduceMotionEnabled
        if #available(iOS 18, *), animated {
            detail.preferredTransition = .zoom(sourceViewProvider: { [weak grid, slot = film.slotID] _ in
                grid?.transitionSource(in: section, slotID: slot)
            })
        }
        navigationController?.pushViewController(detail, animated: animated)
    }
}
