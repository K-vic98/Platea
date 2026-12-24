// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

import SwiftUI

struct CoffeeRow: View {
    let coffee: Coffee
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 14) {
                if !typeSize.isAccessibilitySize {
                    CoffeeArt(coffee: coffee, size: CGSize(width: 72, height: 88))
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text(coffee.name).font(.headline)
                    Text(coffee.notes).font(.subheadline)
                    let prices =
                        typeSize.isAccessibilitySize
                        ? AnyLayout(VStackLayout(alignment: .leading)) : AnyLayout(HStackLayout())
                    prices {
                        Text(coffee.priceLabel).font(.subheadline.weight(.semibold))
                        if let previous = coffee.previousPrice {
                            Text(Coffee.dollars(previous)).strikethrough().font(.footnote)
                                .accessibilityLabel("Previously \(Coffee.dollars(previous))")
                        }
                    }
                }
                Spacer(minLength: 0)
            }
            .padding(.vertical, 12)
            Divider()
        }
        .padding(.horizontal)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
        .accessibilityIdentifier("coffee-\(coffee.id)")
    }
}
