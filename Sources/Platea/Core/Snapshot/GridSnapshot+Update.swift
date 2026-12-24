// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

extension GridSnapshot {
    /// A layout-only edit still needs invalidation even if every identifier stayed in place.
    struct Update {
        let changedItems: [CellID]
        let invalidatesLayout: Bool
    }

    func update(from previous: GridSnapshot) -> Update? {
        let resized = sections.contains { changedLayout(for: $0.id, from: previous) }
        var changed: [CellID] = []
        if slots == previous.slots {
            for (ids, (old, new)) in zip(slots, zip(previous.sections, sections)) {
                for (id, (before, after)) in zip(ids, zip(old.items, new.items)) where !before.matches(after) {
                    changed.append(id)
                }
            }
            guard resized || !changed.isEmpty else { return nil }
        } else {
            for (ids, section) in zip(slots, sections) {
                for (id, model) in zip(ids, section.items) {
                    if let old = previous.values[id], !old.matches(model) { changed.append(id) }
                }
            }
        }
        return Update(changedItems: changed, invalidatesLayout: resized)
    }

    func changedLayout(for id: String, from previous: GridSnapshot) -> Bool {
        guard let old = previous.byID[id], let new = byID[id] else { return false }
        if case .custom = new.layout, old.items.count != new.items.count { return true }
        return old.layout != new.layout || old.spacing != new.spacing
    }
}
