// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

extension Coffee {
    static let guest = Coffee(
        id: 26, name: "Rwanda Kivu", notes: "Orange, black tea, honey",
        brew: .filter, price: 1750, roaster: "Shore", berry: false)

    static let all: [Coffee] = {
        let lots: [(String, String, Selection, Int, Bool)] = [
            ("Ethiopia Guji", "Strawberry, jasmine, peach", .filter, 1480, true),
            ("Brazil Cerrado", "Milk chocolate, cashew", .espresso, 1290, false),
            ("Kenya Nyeri", "Redcurrant, lime", .filter, 1690, true),
            ("Colombia Huila", "Caramel, ripe plum", .decaf, 1600, false),
            ("Costa Rica Tarrazú", "Raspberry, mango, cane sugar", .espresso, 1550, true),
            ("Peru Cajamarca", "Pear, almond, cocoa", .filter, 1390, false),
            ("Rwanda Huye", "Cranberry, red apple", .filter, 1570, true),
            ("Uganda Sipi", "Dark chocolate, hazelnut", .espresso, 1340, false),
            ("Guatemala Antigua", "Prune, walnut, vanilla", .espresso, 1430, false),
            ("Burundi Kayanza", "Blackberry, nectarine", .filter, 1510, true),
            ("Brazil Mogiana", "Biscuit, nougat, cocoa", .decaf, 1460, false),
            ("Colombia Nariño", "Apricot, honey, grapefruit", .filter, 1620, false),
            ("El Salvador Santa Ana", "Cherry, chocolate, almond", .espresso, 1560, true),
            ("Ethiopia Sidamo", "Blueberry, bergamot, tea", .filter, 1490, true),
            ("Mexico Chiapas", "Raisin, toffee", .decaf, 1520, false),
            ("Honduras Copán", "Toffee, pear, plum", .espresso, 1380, false),
            ("India Karnataka", "Spice, roasted almonds", .espresso, 1320, false),
            ("Zambia Mafinga", "Gooseberry, apple, lemon", .filter, 1790, true),
            ("Sumatra Gayo", "Spice, dark honey", .espresso, 1630, false),
            ("Panama Boquete", "Mandarin, white flowers", .filter, 1990, false),
            ("Tanzania Mbeya", "Cranberry, orange, cocoa", .filter, 1670, true),
            ("Peru Cusco", "Marzipan, dried fruit", .espresso, 1400, false),
            ("Kenya Kiambu", "Blackcurrant, cherry", .filter, 1720, true),
            ("Colombia Cauca", "Apple, caramel, almond", .decaf, 1580, false),
        ]
        let shops = ["North", "Origin", "Shore", "Shift"]
        return lots.enumerated().map { id, lot in
            Coffee(
                id: id, name: lot.0, notes: lot.1, brew: lot.2, price: lot.3,
                roaster: shops[id % shops.count], berry: lot.4)
        }
    }()
}
