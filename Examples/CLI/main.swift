// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

import Platea
import PlateaPaging

struct Coffee: GridItemModel, Identifiable {
    let id: String
    let name: String
    var slotID: String { id }
}

enum Failure: Error { case offline }
var page = PageState<Coffee, Int, Failure>(listID: "shop")
let products = [Coffee(id: "guji", name: "Ethiopia Guji"), Coffee(id: "nyeri", name: "Kenya Nyeri")]
guard let first = page.reduce(.appeared) else { fatalError("Missing initial request") }
let next = page.reduce(.loaded(first, items: products, next: 2))
precondition(next == nil)

// snippet.retry
guard let more = page.reduce(.nearEnd) else { fatalError("Missing next page") }
_ = page.reduce(.failed(more, .offline))
guard let retry = page.reduce(.retry), retry.cursor == more.cursor else { fatalError("Missing retry") }
let extra = Coffee(id: "huila", name: "Colombia Huila")
_ = page.reduce(.loaded(retry, items: [products[1], extra], next: nil))
// snippet.end

// snippet.snapshot
let screen = try GridSnapshot([
    GridSection(id: "featured", layout: .rail(width: 160, height: 220), items: [products[0]]),
    GridSection(id: "catalog", layout: .grid(compact: 2, regular: 4, height: 240), items: page.items),
])
// snippet.end
precondition(screen.itemCount == 4 && page.items.count == 3)
for section in screen.sections {
    print("\(section.id): \(section.items.map(\.slotID).joined(separator: ", "))")
}
