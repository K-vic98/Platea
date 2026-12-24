// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

import PlateaSwiftUI
import SwiftUI

struct CoffeeCatalog: View {
    @State private var market = Market()
    @State private var selection: Coffee?
    @State private var sorting = false
    @State private var error: String?

    var body: some View {
        NavigationStack {
            PlateaView(
                CatalogGrid.sections(for: market),
                onAction: handle,
                onError: { error = String(describing: $0) },
                configure: CatalogGrid.configure
            )
            .navigationTitle("Beans")
            .searchable(
                text: Binding(
                    get: { market.query },
                    set: { query in
                        market.query = query
                        reload()
                    }), placement: .navigationBarDrawer(displayMode: .always), prompt: "Coffee"
            )
            .refreshable {
                if market.canUpdateShelf {
                    withAnimation { market.updateShelf() }
                } else {
                    load(.refresh)
                }
            }
            .overlay {
                if let error {
                    Text(error).padding()
                } else if market.page.isEmpty && !market.query.isEmpty {
                    if #available(iOS 17, *) {
                        ContentUnavailableView.search(text: market.query)
                    } else {
                        Text("No matching coffee")
                    }
                }
            }
            .confirmationDialog("Sort by", isPresented: $sorting) {
                ForEach(Market.Order.allCases, id: \.self) { order in
                    Button(order.rawValue) {
                        withAnimation {
                            market.order = order
                            reload()
                        }
                    }
                }
            }
            .sheet(item: $selection) { coffee in CoffeeSheet(coffee: coffee) }
            .onAppear { load(.appeared) }
        }
    }

    private func handle(_ action: CatalogGrid.Action) {
        switch action {
        case .sort: sorting = true
        case .show(let coffee): selection = coffee
        case .more: load(.nearEnd)
        }
    }

    private func reload() {
        _ = market.page.reduce(.reset)
        load(.appeared)
    }

    private func load(_ event: Market.Page.Event) {
        var request = market.page.reduce(event)
        while let current = request {
            let response = market.response(to: current)
            request = market.page.reduce(response)
        }
    }
}

#Preview("Coffee catalog") { CoffeeCatalog() }
