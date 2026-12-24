// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

import Foundation

extension Coffee {
    var priceLabel: String { Self.dollars(price) }
    static func dollars(_ value: Int) -> String {
        (Decimal(value) / 100).formatted(.currency(code: "USD").locale(Locale(identifier: "en_US")))
    }
    var info: String { "\(roaster)  ·  \(brew.rawValue)  ·  250 g" }

    var recipe: String {
        switch brew {
        case .espresso:
            "Use 18 g of finely ground coffee for 36 g of espresso. Aim for 25–30 seconds and adjust the grind to taste."
        case .filter:
            "Pour 250 ml of water over 15 g of medium-ground coffee. Allow 2½ to 3 minutes for the water to drain."
        default:
            "Add 300 ml of water to 18 g of coarsely ground coffee. Steep for 4 minutes, then press the plunger down slowly."
        }
    }
}
