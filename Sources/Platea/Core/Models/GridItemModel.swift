// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

/// A display value. Include all visible properties in equality.
public protocol GridItemModel: Equatable, Sendable {
    /// A placement within one section. Give repeated products distinct slots.
    var slotID: String { get }
}

extension GridItemModel where Self: Identifiable, ID == String {
    /// Use the model ID when it occurs only once per section. Supply a distinct slot for repeated placements.
    public var slotID: String { id }
}

extension GridItemModel {
    func matches(_ other: any GridItemModel) -> Bool { (other as? Self) == self }
}
