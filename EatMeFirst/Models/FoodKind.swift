import Foundation

enum FoodKind: String, CaseIterable, Identifiable {
    case healthy, everyday, junk
    var id: String { rawValue }
    var title: String { rawValue.capitalized }
    var symbol: String {
        switch self {
        case .healthy: "carrot.fill"
        case .everyday: "fork.knife"
        case .junk: "birthday.cake.fill"
        }
    }

    private static let junkWords = ["chocolate", "ice cream", "chips", "crisps", "cookie", "biscuit", "cake", "candy", "sweets",
        "soda", "cola", "coke", "pepsi", "pizza", "burger", "fries", "donut", "doughnut", "pastry", "nugget", "jelly",
        "instant noodle", "maggi", "popcorn", "milkshake", "energy drink", "brownie", "pudding"]
    private static let healthyWords = ["apple", "banana", "berr", "grape", "orange", "lemon", "mango", "avocado", "tomato", "melon",
        "pear", "peach", "kiwi", "papaya", "carrot", "broccoli", "spinach", "lettuce", "salad", "cucumber", "onion", "pepper",
        "mushroom", "corn", "cabbage", "cauliflower", "eggplant", "egg", "yogurt", "yoghurt", "curd", "chicken", "fish", "salmon",
        "tuna", "shrimp", "tofu", "lentil", "dal", "bean", "chickpea", "oats", "oatmeal", "almond", "walnut", "hummus"]

    /// A starting guess from the name. People can always change it.
    static func guess(for name: String) -> FoodKind {
        let lower = name.lowercased()
        if junkWords.contains(where: lower.contains) { return .junk }
        return healthyWords.contains(where: lower.contains) ? .healthy : .everyday
    }
}

enum FoodSort: String, CaseIterable, Identifiable {
    case date, healthy, junk, name, added
    var id: String { rawValue }
    var title: String {
        switch self {
        case .date: "Use-By Date"
        case .healthy: "Healthy First"
        case .junk: "Junk First"
        case .name: "Name"
        case .added: "Recently Added"
        }
    }
    var symbol: String {
        switch self {
        case .date: "calendar"
        case .healthy: "carrot"
        case .junk: "birthday.cake"
        case .name: "textformat"
        case .added: "clock"
        }
    }

    struct Group: Identifiable {
        var title: String, symbol: String, items: [FoodItem]
        var id: String { title }
    }

    func groups(_ items: [FoodItem], now: Date = .now) -> [Group] {
        let byDate = items.sorted { $0.expiryDate < $1.expiryDate }
        let groups: [Group]
        switch self {
        case .date:
            groups = Urgency.allCases.map { u in
                Group(title: u.title, symbol: u.symbol, items: byDate.filter { Urgency(daysLeft: $0.daysLeft(from: now)) == u })
            }
        case .healthy, .junk:
            let kinds = self == .healthy ? FoodKind.allCases : FoodKind.allCases.reversed()
            groups = kinds.map { k in Group(title: k.title, symbol: k.symbol, items: byDate.filter { $0.kind == k }) }
        case .name:
            groups = [Group(title: title, symbol: symbol, items: items.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending })]
        case .added:
            groups = [Group(title: title, symbol: symbol, items: items.sorted { $0.addedDate > $1.addedDate })]
        }
        return groups.filter { !$0.items.isEmpty }
    }
}
