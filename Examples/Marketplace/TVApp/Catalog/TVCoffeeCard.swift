// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

import SwiftUI
import UIKit

struct TVCoffeeCard: View {
    let coffee: Coffee
    let art: UIImage
    let isFocused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Image(uiImage: art).resizable().frame(height: 240).accessibilityHidden(true)
                .overlay {
                    if isFocused {
                        RoundedRectangle(cornerRadius: 12).strokeBorder(.primary, lineWidth: 7)
                    }
                }
            Text(coffee.name).font(.headline).lineLimit(1).minimumScaleFactor(0.8)
            Text(coffee.priceLabel).font(.caption).foregroundStyle(.secondary)
        }
    }
}
