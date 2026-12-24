// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

import SwiftUI

struct CoffeeSheet: View {
    let coffee: Coffee
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    CoffeeArt(coffee: coffee, size: CGSize(width: 180, height: 212))
                        .frame(maxWidth: .infinity)
                    Text(coffee.info)
                    Text(coffee.notes).font(.title3)
                    Text("Brew guide").font(.headline).accessibilityAddTraits(.isHeader)
                    Text(coffee.recipe)
                }.padding()
            }
            .navigationTitle(coffee.name)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button {
                        dismiss()
                    } label: {
                        Label("Done", systemImage: "checkmark")
                    }
                }
            }
        }
    }
}
