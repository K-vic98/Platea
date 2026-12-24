// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

import PlateaPaging
import Testing

extension PageState {
    mutating func requireRequest(
        for event: Event,
        sourceLocation: SourceLocation = #_sourceLocation
    ) throws -> Request {
        let request = reduce(event)
        return try #require(request, sourceLocation: sourceLocation)
    }
}
