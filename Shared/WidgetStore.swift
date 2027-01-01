import Foundation

/// The small copy of the food list that the app hands to its widgets.
struct SharedFood: Codable, Equatable {
    var name: String
    var emoji: String
    var expiry: Date

    func daysLeft(from now: Date) -> Int { Calendar.current.daysBetween(now, expiry) }
}

extension Calendar {
    func daysBetween(_ start: Date, _ end: Date) -> Int {
        dateComponents([.day], from: startOfDay(for: start), to: startOfDay(for: end)).day ?? 0
    }
}

enum WidgetStore {
    /// Matches Config/EatMeFirst.entitlements: "group." plus the app's bundle identifier.
    private static var defaults: UserDefaults? {
        var id = Bundle.main.bundleIdentifier ?? ""
        if id.hasSuffix(".widget") { id.removeLast(".widget".count) }
        return UserDefaults(suiteName: "group." + id)
    }

    static func save(_ foods: [SharedFood]) {
        guard let data = try? JSONEncoder().encode(foods) else { return }
        defaults?.set(data, forKey: "foods")
    }

    static func load() -> [SharedFood] {
        guard let data = defaults?.data(forKey: "foods") else { return [] }
        return (try? JSONDecoder().decode([SharedFood].self, from: data)) ?? []
    }

    /// Food that hasn't passed its date, soonest first.
    static func upcoming(_ foods: [SharedFood], now: Date) -> [SharedFood] {
        foods.filter { $0.daysLeft(from: now) >= 0 }.sorted { $0.expiry < $1.expiry }
    }
}
