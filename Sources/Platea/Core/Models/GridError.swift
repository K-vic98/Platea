// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

/// A structural or registration error. Invalid submissions leave the last valid screen intact.
public enum GridError: Error, Equatable, Sendable {
    /// The repeated section ID, including IDs reserved by empty sections.
    case duplicateSection(String)
    /// The section ID and the slot ID repeated within that section.
    case duplicateSlot(section: String, slot: String)
    /// The section ID for an invalid layout, spacing, boundary height or looping grid placement.
    /// Registering a custom layout with an empty key reports the empty string.
    case invalidLayout(String)
    /// The model type name or `layout:<key>` for a missing registration.
    case unregistered(String)
    /// The model type name, `layout:<key>` or UIKit element kind already registered on this controller.
    case alreadyRegistered(String)
}
