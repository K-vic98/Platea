// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

/// One instance per logical list. The client executes each returned request
/// and includes it in the resulting event. This type performs no I/O.
public struct PageState<Item, Cursor, Failure>: Sendable, Equatable
where
    Item: Identifiable & Equatable & Sendable, Item.ID: Sendable,
    Cursor: Hashable & Sendable, Failure: Equatable & Sendable
{

    /// The operation the caller should execute or retry.
    public enum Load: Equatable, Sendable {
        /// The first page of a new list.
        case initial
        /// A replacement first page while the existing items stay visible.
        case refresh
        /// A page following an opaque server cursor.
        case more(Cursor)
    }

    /// The visible state of the latest accepted operation.
    public enum Phase: Equatable, Sendable {
        /// Awaiting the first load, or cleared by reset.
        case idle
        /// A single attempt is active. Previously committed content remains available.
        case loading(Request)
        /// The latest content is available, including a successful empty result.
        case ready
        /// The operation failed. Retry starts a fresh attempt and keeps any committed content.
        case failed(Load, Failure)
    }

    /// An input from the screen or the app-owned request executor.
    public enum Event: Equatable, Sendable {
        /// Start while idle, or resume a cancelled continuation when there are no cards to trigger it.
        case appeared
        /// Supersede an append. A first-page request already in flight is reused.
        case refresh
        /// Request the next page if ready and a cursor exists.
        case nearEnd
        /// Repeat the failed operation with a fresh request token.
        case retry
        /// Ignore the pending result while keeping the last committed page.
        case cancel
        /// Clear the list while retaining the serial counter.
        case reset
        /// Commit a page, merging duplicates by ID and preserving their first position.
        case loaded(Request, items: [Item], next: Cursor?)
        /// Record an error only if the request is still current.
        case failed(Request, Failure)
    }

    /// Unique among lists that may receive each other's responses.
    public let listID: String
    /// The last accepted transition.
    public private(set) var phase: Phase = .idle
    /// Committed items in stable display order.
    public private(set) var items: [Item] = []
    /// The continuation cursor, retained across failure and cancellation.
    public private(set) var next: Cursor?
    /// True for a successfully loaded empty result with no remaining cursor.
    public var isEmpty: Bool { phase == .ready && items.isEmpty && next == nil }
    /// True when a near-end signal can start another page now.
    public var canLoadMore: Bool { phase == .ready && next != nil }
    /// The only request whose success or failure can currently change this list.
    public var activeRequest: Request? {
        guard case .loading(let request) = phase else { return nil }
        return request
    }

    private var positions: [Item.ID: Int] = [:]
    private var consumed: Set<Cursor> = []
    private var serial: UInt64 = 0

    /// Create a list once. Send a reset event when its query changes.
    public init(listID: String) { self.listID = listID }

    /// Apply one event synchronously. The app owns the request task and its cancellation.
    ///
    /// Pass back the exact request. Equal list IDs and serial numbers do not identify an attempt.
    /// - Returns: The next request to execute. Even a successful response can return a
    ///   follow-up if it adds no new items and supplies a previously unseen cursor.
    public mutating func reduce(_ event: Event) -> Request? {
        switch event {
        case .appeared:
            if items.isEmpty, canLoadMore, let next { return start(.more(next)) }
            guard phase == .idle else { return nil }
            return start(.initial)

        case .refresh:
            switch phase {
            case .idle, .failed(.initial, _): return start(.initial)
            case .loading(let request) where request.cursor == nil: return nil
            default: return start(.refresh)
            }

        case .nearEnd:
            guard canLoadMore, let next else { return nil }
            return start(.more(next))

        case .retry:
            guard case .failed(let load, _) = phase else { return nil }
            return start(load)

        case .cancel:
            if case .loading(let request) = phase {
                phase = request.load == .initial ? .idle : .ready
            }

        case .reset:
            clearItems()
            phase = .idle

        case .failed(let request, let failure):
            guard activeRequest == request else { return nil }
            phase = .failed(request.load, failure)

        case .loaded(let request, let page, let cursor):
            guard activeRequest == request else { return nil }
            if let token = request.cursor {
                consumed.insert(token)
            } else {
                clearItems()
            }
            let previousCount = items.count
            for item in page {
                if let index = positions[item.id] {
                    items[index] = item
                } else {
                    items.append(item)
                    positions[item.id] = items.indices.last
                }
            }
            next = cursor.flatMap { consumed.contains($0) ? nil : $0 }
            phase = .ready
            // A filtered or overlapping page may produce no new cell to trigger willDisplay.
            if items.count == previousCount, let next { return start(.more(next)) }
        }
        return nil
    }

    private mutating func start(_ load: Load) -> Request {
        serial += 1
        let request = Request(listID: listID, serial: serial, load: load)
        phase = .loading(request)
        return request
    }

    private mutating func clearItems() {
        items = []
        positions = [:]
        consumed = []
        next = nil
    }
}
