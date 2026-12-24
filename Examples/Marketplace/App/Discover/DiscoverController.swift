// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

import Platea
import PlateaPaging
import UIKit

@MainActor
final class DiscoverController: UIViewController {
    private let store: ShopStore
    let grid = PlateaController()
    private let loader = DiscoverLoader()
    var shelves: [DiscoverLoader.Shelf] { loader.shelves }
    private var impressions: [GridImpression] = []
    let counter = UIBarButtonItem()
    private(set) var inserted = false
    private var lastTraits: UITraitCollection?

    init(store: ShopStore) {
        self.store = store
        super.init(nibName: nil, bundle: nil)
        title = "Discover"
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground
        addChild(grid)
        grid.preservesReadingPosition = true
        grid.preservesRailPositions = true
        grid.collectionView.allowsFocus = true
        grid.collectionView.selectionFollowsFocus = false
        grid.canFocusItem = { [weak self] section, slot in
            if slot == "heading" { return false }
            guard slot == "status" else { return true }
            return self?.shelves.contains { "status." + $0.sectionID == section && $0.phase == .failed(.offline) }
                == true
        }
        grid.view.frame = view.bounds
        grid.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        view.addSubview(grid.view)
        grid.didMove(toParent: self)
        setContentScrollView(grid.collectionView)
        if #available(iOS 17, *) {
            registerForTraitChanges([
                UITraitUserInterfaceStyle.self, UITraitPreferredContentSizeCategory.self, UITraitDisplayScale.self,
            ]) {
                (screen: DiscoverController, _) in screen.view.setNeedsLayout()
            }
        }
        loader.onChange = { [weak self] in self?.render() }
        do {
            try DiscoverGrid.register(
                in: grid,
                onSelect: { [weak self] in self?.show($0) },
                onRetry: { [weak loader] in loader?.retry($0) }
            )
        } catch { preconditionFailure("Discover registration \(error)") }
        grid.onImpression { [weak self] event in
            guard let self, shelves.contains(where: { $0.sectionID == event.sectionID }) else { return }
            impressions.append(event)
            counter.title = "\(impressions.count) views"
        }
        counter.primaryAction = UIAction(title: "0 views") { [weak self] _ in self?.showImpressions() }
        counter.accessibilityLabel = "View impressions"
        reload(failMiddle: ProcessInfo.processInfo.arguments.contains("-failed-shelf"))
    }

    override func willMove(toParent parent: UIViewController?) {
        if parent == nil { loader.cancelLoads() }
        super.willMove(toParent: parent)
    }

    override func viewDidDisappear(_ animated: Bool) {
        super.viewDidDisappear(animated)
        if isMovingFromParent || navigationController?.isBeingDismissed == true { loader.cancelLoads() }
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        if lastTraits != traitCollection { render() }
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        grid.isImpressionTrackingPaused = false
    }

    func reload(policy next: SectionLoadingPolicy? = nil, failMiddle: Bool = false) {
        loader.reload(policy: next, failMiddle: failMiddle)
        updateMenu(policy: loader.policy)
    }

    func failEspresso() {
        loader.failEspresso()
    }

    func toggleGuest() {
        inserted.toggle()
        render()
        updateMenu(policy: loader.policy)
    }

    private func render() {
        lastTraits = traitCollection
        let sections = DiscoverGrid.sections(
            for: shelves, favorites: store.market.favorites, inserted: inserted, traits: traitCollection)
        do { try grid.render(sections) } catch { assertionFailure("Discover sections \(error)") }
    }

    private func showImpressions() {
        let lines = impressions.suffix(6).reversed().map { event in
            let coffee = (Coffee.all + [.guest]).first { "lot-\($0.id)" == event.slotID }
            return "\(coffee?.name ?? event.slotID) • \(Int(event.visibleFraction * 100))%"
        }
        let details = lines.isEmpty ? "No views recorded yet." : lines.joined(separator: "\n")
        let alert = UIAlertController(
            title: "Recent views", message: "At least 50% visible for one second.\n\n" + details,
            preferredStyle: .alert)
        grid.isImpressionTrackingPaused = true
        alert.addAction(
            .init(title: "Reset", style: .default) { [weak self] _ in
                self?.impressions.removeAll()
                self?.counter.title = "0 views"
                self?.grid.resetImpressions()
                self?.grid.isImpressionTrackingPaused = false
            })
        alert.addAction(
            .init(title: "Done", style: .cancel) { [weak self] _ in self?.grid.isImpressionTrackingPaused = false })
        present(alert, animated: true)
    }

    private func show(_ coffee: Coffee) {
        grid.isImpressionTrackingPaused = true
        let detail = CoffeeDetail(coffee: coffee, saved: store.market.favorites.contains(coffee.id))
        detail.toggle = { [weak self] in
            self?.store.market.toggleFavorite(coffee.id)
            self?.render()
        }
        detail.add = { [weak self] in self?.store.change(coffee, by: 1) }
        let navigation = UINavigationController(rootViewController: detail)
        navigation.modalPresentationStyle = .fullScreen
        present(navigation, animated: true)
    }
}
