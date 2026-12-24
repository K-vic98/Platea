// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

import Foundation

extension SectionState {
    /// Return this exact token with the result of a client-owned task.
    public struct Request: Equatable, Sendable {
        /// The block that started this request.
        public let sectionID: String
        /// A local diagnostic counter that survives reset.
        /// Two screens can share a section ID and serial. Match the full request when a response arrives.
        public let serial: UInt64

        private let attempt = UUID()

        init(sectionID: String, serial: UInt64) {
            self.sectionID = sectionID
            self.serial = serial
        }
    }
}
