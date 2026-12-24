// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

import PlateaPaging

actor SectionConsumer {
    private var received: [Int] = []

    func run() async -> [Int] {
        let policy = SectionLoadingPolicy(presentation: .together)
        await policy.load([3, 1, 2]) { id in
            await Task.yield()
            return id
        } onUpdate: { batch in
            self.preconditionIsolated()
            received.append(contentsOf: batch.map(\.result))
        }
        return received
    }
}
