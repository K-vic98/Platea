// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

import Platea
import PlateaPaging
import UIKit

@MainActor
final class MarketController: UIViewController, UISearchResultsUpdating {
    private let grid = PlateaController()
    let search = UISearchController(searchResultsController: nil)
    private let section: Market.Tab
    let store: ShopStore
    var market: Market {
        get { store.market }
        set { store.market = newValue }
    }
    private var loading: Task<Void, Never>?
    private(set) var listMode = false
    private(set) var repeatsCatalog = false
    private var previewingSkeleton = false
    private var presentedProducts: [Coffee] = []
    private var lastWidth: CGFloat = 0
    private var lastTraits: UITraitCollection?

    init(tab: Market.Tab, store: ShopStore) {
        self.section = tab
        self.store = store
        super.init(nibName: nil, bundle: nil)
        navigationItem.title = ["Beans", "Favorites", "Cart"][tab.rawValue]
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground
        addChild(grid)
        let collection = grid.collectionView
        collection.backgroundColor = .systemBackground
        collection.alwaysBounceVertical = section != .shop
        collection.keyboardDismissMode = .onDrag
        collection.allowsFocus = true
        collection.selectionFollowsFocus = false
        collection.accessibilityIdentifier = "marketplace"
        collection.contentInset.top = 2
        grid.preservesReadingPosition = true
        grid.canFocusItem = { _, slot in !slot.hasPrefix("placeholder-") }
        grid.view.frame = view.bounds
        grid.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        view.addSubview(grid.view)
        grid.didMove(toParent: self)
        setContentScrollView(collection)
        if #available(iOS 17.0, *) {
            registerForTraitChanges([
                UITraitUserInterfaceStyle.self, UITraitPreferredContentSizeCategory.self,
                UITraitHorizontalSizeClass.self,
            ]) { (screen: MarketController, _) in
                screen.view.setNeedsLayout()
            }
        }
        do {
            try registerComponents(in: grid)
        } catch {
            preconditionFailure("Shop registration \(error)")
        }
        guard section == .shop else { return }
        definesPresentationContext = true
        search.obscuresBackgroundDuringPresentation = false
        search.searchResultsUpdater = self
        search.searchBar.placeholder = "Coffee"
        search.searchBar.searchTextField.accessibilityLabel = "Search coffee"
        search.searchBar.searchTextField.accessibilityHint = "Search by origin, roaster, or flavor."
        navigationItem.searchController = search
        navigationItem.hidesSearchBarWhenScrolling = false
        grid.onRefresh { [weak self] in
            self?.load(.refresh)
            await self?.loading?.value
        }
        updateMenu()
        load(.appeared)
        if ProcessInfo.processInfo.arguments.contains("-showcase") {
            playShowcase()
        }
    }

    override var keyCommands: [UIKeyCommand]? {
        guard section == .shop else { return super.keyCommands }
        return (super.keyCommands ?? []) + [
            UIKeyCommand(title: "Find Coffee", action: #selector(findCoffee), input: "f", modifierFlags: .command),
            UIKeyCommand(
                title: "Refresh Coffee", action: #selector(refreshCoffee), input: "r", modifierFlags: .command),
        ]
    }

    @objc private func findCoffee() {
        search.isActive = true
        search.searchBar.searchTextField.becomeFirstResponder()
    }

    @objc private func refreshCoffee() { load(.refresh) }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        render()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        let width = view.safeAreaLayoutGuide.layoutFrame.width
        let traits = traitCollection
        guard width > 40, lastWidth != width || lastTraits != traits else { return }
        lastWidth = width
        lastTraits = traits
        render()
    }

    func setListMode(_ list: Bool) {
        listMode = list
        updateMenu()
        render()
    }

    func toggleCatalogRepeat() {
        repeatsCatalog.toggle()
        updateMenu()
        render()
    }

    func updateShelf() {
        guard market.canUpdateShelf else { return }
        market.updateShelf()
        updateMenu()
        render(animated: true)
    }

    func previewSkeleton() {
        restart(skeleton: true)
    }

    func updateSearchResults(for searchController: UISearchController) {
        let term = searchController.searchBar.text ?? ""
        guard market.query != term else { return }
        market.query = term
        restart()
    }

    func resetShop() {
        guard section == .shop else {
            tabBarController?.selectedIndex = 0
            return
        }
        market.query = ""
        search.searchBar.text = nil
        search.isActive = false
        market.selection = .all
        updateMenu()
        restart()
    }

    func restart(fail: Bool = false, skeleton: Bool = false) {
        grid.cancelPrefetching()
        previewingSkeleton = skeleton
        if fail || skeleton { presentedProducts = [] }
        loading?.cancel()
        _ = market.page.reduce(.reset)
        if fail || skeleton {
            let view = grid.collectionView
            view.setContentOffset(.init(x: 0, y: -view.adjustedContentInset.top), animated: false)
        }
        load(.appeared, fail: fail)
    }

    func load(_ event: Market.Page.Event, fail: Bool = false) {
        guard let request = market.page.reduce(event) else { return }
        loading?.cancel()
        navigationItem.leftBarButtonItem?.isEnabled = market.canUpdateShelf
        if presentedProducts.isEmpty { render() }
        let delay: Duration = previewingSkeleton ? .seconds(2) : .milliseconds(210)
        loading = Task { [weak self] in
            var current = request
            while true {
                do { try await Task.sleep(for: delay) } catch { return }
                guard let self, !Task.isCancelled else { return }
                let response = fail ? Market.Page.Event.failed(current, .offline) : market.response(to: current)
                guard let next = market.page.reduce(response) else {
                    let animate = previewingSkeleton || !presentedProducts.isEmpty
                    previewingSkeleton = false
                    render(animated: animate)
                    return
                }
                current = next
            }
        }
    }

    func render(animated: Bool = false) {
        guard lastWidth > 40, let traits = lastTraits else { return }
        if section == .shop {
            navigationItem.leftBarButtonItem?.isEnabled = market.canUpdateShelf
            if market.page.activeRequest == nil || !market.page.items.isEmpty {
                presentedProducts = market.displayed
            }
            grid.isLoading = presentedProducts.isEmpty && market.page.activeRequest != nil && !previewingSkeleton
        }
        let layout = MarketSections(
            market: market, width: lastWidth, traits: traits, listMode: listMode,
            repeatsCatalog: repeatsCatalog, previewingSkeleton: previewingSkeleton)
        let content = layout.make(for: section, products: presentedProducts)
        var sections = content.sections
        if #available(iOS 17, *) {
            grid.contentUnavailableConfiguration = content.empty.map { info in
                var config = UIContentUnavailableConfiguration.empty()
                config.text = info.title
                config.image = UIImage(systemName: info.image)
                config.button.title = info.action
                config.buttonProperties.primaryAction = UIAction { [weak self] _ in self?.resetShop() }
                return config
            }
        } else if let empty = content.empty {
            sections.append(layout.notice("\(empty.title). \(empty.action)", .shop))
        }
        do {
            try grid.render(sections, animated: animated)
        } catch { assertionFailure("Shop sections \(error)") }
    }

    func adjust(_ coffee: Coffee, by delta: Int) {
        store.change(coffee, by: delta)
        render()
    }

    /// Opt-in, one-shot walkthrough for running the example from Xcode.
    private func playShowcase() {
        Task { [weak self] in
            do { try await Task.sleep(for: .seconds(2)) } catch { return }
            self?.updateShelf()
            do { try await Task.sleep(for: .seconds(2)) } catch { return }
            self?.updateShelf()
            do { try await Task.sleep(for: .seconds(2)) } catch { return }
            self?.previewSkeleton()
        }
    }
}
