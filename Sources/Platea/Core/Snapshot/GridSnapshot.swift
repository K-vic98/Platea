// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

/// An immutable, validated screen description that can be built off the main actor.
///
/// A snapshot checks placement and geometry. The controller checks model and custom
/// layout registrations on the main actor. Empty sections reserve their IDs during
/// validation and are omitted from display, equality and updates.
public struct GridSnapshot: Equatable, Sendable {
    /// Nonempty sections in display order.
    public let sections: [GridSection]
    /// Number of displayed placements, including repeated products.
    public var itemCount: Int { values.count }

    let values: [CellID: any GridItemModel]
    let slots: [[CellID]]
    let byID: [String: GridSection]
    private let renderers: [any GridItemModel.Type]

    /// An empty screen suitable for clearing the collection.
    public init() {
        sections = []
        values = [:]
        slots = []
        byID = [:]
        renderers = []
    }

    // Many sections can share one large array. Bound the allocation until their IDs pass validation.
    static func initialCapacity(for sections: some Sequence<GridSection>) -> Int {
        let limit = 16_384
        var capacity = 0
        for section in sections {
            if section.items.count >= limit - capacity { return limit }
            capacity += section.items.count
        }
        return capacity
    }

    /// Validates IDs and layout dimensions in display order.
    /// - Throws: A structural error identifying the first invalid placement or section.
    public init(_ sections: [GridSection]) throws(GridError) {
        var visible: [GridSection] = []
        var seen = Set<String>()
        var types = Set<ObjectIdentifier>()
        var renderers: [any GridItemModel.Type] = []
        var byID: [String: GridSection] = [:]
        var slots: [[CellID]] = []
        var values = [CellID: any GridItemModel](minimumCapacity: Self.initialCapacity(for: sections))
        for section in sections {
            guard seen.insert(section.id).inserted else { throw .duplicateSection(section.id) }
            guard !section.items.isEmpty else { continue }
            if let last = visible.last, case .loopingGrid = last.layout { throw .invalidLayout(last.id) }
            guard section.layout.valid, section.spacing.valid else { throw .invalidLayout(section.id) }
            var used = Set<String>(minimumCapacity: section.items.count)
            let ids = try section.items.map { model throws(GridError) -> CellID in
                let slot = model.slotID
                guard used.insert(slot).inserted else { throw .duplicateSlot(section: section.id, slot: slot) }
                let type = type(of: model)
                let renderer = ObjectIdentifier(type)
                if types.insert(renderer).inserted { renderers.append(type) }
                let id = CellID(section: section.id, slot: slot, renderer: renderer)
                values[id] = model
                return id
            }
            visible.append(section)
            byID[section.id] = section
            slots.append(ids)
        }
        self.sections = visible
        self.byID = byID
        self.values = values
        self.slots = slots
        self.renderers = renderers
    }

    /// Compare nonempty sections in display order, including layouts, spacing, placements and display values.
    public static func == (lhs: Self, rhs: Self) -> Bool {
        guard lhs.slots == rhs.slots else { return false }
        for section in lhs.sections where lhs.changedLayout(for: section.id, from: rhs) { return false }
        for (left, right) in zip(lhs.sections, rhs.sections) {
            guard left.items.elementsEqual(right.items, by: { $0.matches($1) }) else { return false }
        }
        return true
    }

    /// A nil slot selects the first item. Every stored section has at least one.
    func position(in sectionID: String, slot: String?) -> (section: Int, item: Int)? {
        guard let section = sections.firstIndex(where: { $0.id == sectionID }) else { return nil }
        guard let slot else { return (section, 0) }
        guard let item = slots[section].firstIndex(where: { $0.slot == slot }) else { return nil }
        return (section, item)
    }

    func validate(registered: Set<ObjectIdentifier>) throws(GridError) {
        for type in renderers where !registered.contains(ObjectIdentifier(type)) {
            throw .unregistered(String(reflecting: type))
        }
    }
}
