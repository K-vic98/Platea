// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

/// Independent state for one replaceable block of a screen.
///
/// Keep a stable ID for each block. Copying an active state preserves its request.
/// New attempts have independent identities, even on a newly created screen.
public struct SectionState<Value: Equatable & Sendable, Failure: Equatable & Sendable>: Equatable, Sendable {
    /// The last accepted transition. A failed refresh can still have a visible value.
    public enum Phase: Equatable, Sendable {
        /// Awaiting the first load, or cleared by reset.
        case idle
        /// A single attempt is active. Previously committed content remains available.
        case loading(Request)
        /// The latest content is available, including a successful empty result.
        case ready
        /// The attempt failed. The last successful value remains available, if any.
        case failed(Failure)
    }

    /// An input from the client or a request completion.
    public enum Event: Equatable, Sendable {
        /// Start only from idle. After a failure, use `retry` or `refresh` explicitly.
        case appeared
        /// Start a load unless a request is already active. Keep any previous value during the load.
        case refresh
        /// Start a new attempt only after failure. Initial loads and refreshes retry the same way.
        case retry
        /// Invalidate an active request and return to ready if a value exists, otherwise idle.
        /// With no active request the phase stays unchanged. Cancel the client task separately.
        case cancel
        /// Clear the value and invalidate the request. The attempt counter survives.
        case reset
        /// Replace this section with the returned value, including a successful empty value.
        case loaded(Request, Value)
        /// Record an error, preserving any previous content.
        case failed(Request, Failure)
    }

    /// A stable section identifier, independent of display order.
    public let sectionID: String
    /// The last successful response since reset, retained during refresh, failure and retry.
    /// When `Value` is optional, a successful nil is `.some(nil)`. Only `.none` means no success yet.
    public private(set) var value: Value?
    /// The load phase for this block alone.
    public private(set) var phase: Phase = .idle
    /// Only this request can change the block through a completion event.
    public var activeRequest: Request? {
        guard case .loading(let request) = phase else { return nil }
        return request
    }
    private var serial: UInt64 = 0

    /// Create a state for a single section.
    public init(sectionID: String) { self.sectionID = sectionID }

    /// Execute a returned request in the client. Cancel the underlying task separately.
    public mutating func reduce(_ event: Event) -> Request? {
        switch event {
        case .appeared:
            guard phase == .idle else { return nil }
        case .refresh:
            guard activeRequest == nil else { return nil }
        case .retry:
            guard case .failed = phase else { return nil }
        case .cancel:
            if activeRequest != nil { phase = value == nil ? .idle : .ready }
            return nil
        case .reset:
            value = nil
            phase = .idle
            return nil
        case .loaded(let request, let result):
            guard activeRequest == request else { return nil }
            value = .some(result)
            phase = .ready
            return nil
        case .failed(let request, let error):
            guard activeRequest == request else { return nil }
            phase = .failed(error)
            return nil
        }
        serial += 1
        let request = Request(sectionID: sectionID, serial: serial)
        phase = .loading(request)
        return request
    }
}
