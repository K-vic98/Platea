// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

/// Adapts an existing value without adding a conformance to its type.
///
/// Use a stable slot and an immutable comparison value that includes every input to rendering and prefetch.
/// Equality compares the slot and content. Activation receives the value from the active snapshot, even
/// when two successive values have the same content. Use a separate model to keep large payloads out of UI.
public struct GridItemAdapter<Value: Sendable, Content: Equatable & Sendable>: GridItemModel {
    /// The client value available during configuration and selection.
    public let value: Value
    /// The placement in this section, independent of the value's business ID.
    public let slotID: String
    private let content: Content

    /// Compare a projection such as an immutable presentation key or a revision.
    public init(_ value: Value, slotID: String, content: Content) {
        self.value = value
        self.slotID = slotID
        self.content = content
    }

    /// Compare the entire value when it already has the desired equality.
    public init(_ value: Value, slotID: String) where Value == Content {
        self.init(value, slotID: slotID, content: value)
    }

    /// Compare placement and display content without retaining comparison closures.
    public static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.slotID == rhs.slotID && lhs.content == rhs.content
    }
}
