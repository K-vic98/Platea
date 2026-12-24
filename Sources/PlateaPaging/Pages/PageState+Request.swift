// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

import Foundation

extension PageState {
    /// A token for one attempt. Pass this exact value back with the result.
    public struct Request: Equatable, Sendable {
        /// The logical list that owns this attempt.
        public let listID: String
        /// A monotonically increasing number within this state's lifetime.
        /// Two screens can share a list ID and serial. Match the full request when a response arrives.
        public let serial: UInt64

        private let attempt = UUID()
        /// The operation to execute.
        public let load: Load
        /// The continuation cursor, or nil when requesting the first page.
        public var cursor: Cursor? {
            guard case .more(let value) = load else { return nil }
            return value
        }

        init(listID: String, serial: UInt64, load: Load) {
            self.listID = listID
            self.serial = serial
            self.load = load
        }
    }
}
