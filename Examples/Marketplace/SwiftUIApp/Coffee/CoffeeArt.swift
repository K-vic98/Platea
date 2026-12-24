// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

import SwiftUI
import UIKit

struct CoffeeArt: View {
    let coffee: Coffee
    let size: CGSize
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.displayScale) private var scale

    var body: some View {
        let traits = UITraitCollection(userInterfaceStyle: colorScheme == .dark ? .dark : .light)
        Image(uiImage: PackArt.image(coffee, size: size, traits: traits, displayScale: scale))
            .accessibilityHidden(true)
    }
}
