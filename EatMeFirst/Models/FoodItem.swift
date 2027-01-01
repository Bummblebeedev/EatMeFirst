import Foundation
import SwiftData

enum FoodStatus: String { case active, eaten, wasted }

enum StoragePlace: String, CaseIterable, Identifiable {
    case fridge, freezer, pantry
    var id: String { rawValue }
    var title: String { rawValue.capitalized }
    var symbol: String {
        switch self {
        case .fridge: "refrigerator"
        case .freezer: "snowflake"
        case .pantry: "cabinet"
        }
    }
}

@Model
final class FoodItem {
    var name: String = ""
    var emoji: String = "🍽️"
    var expiryDate: Date = Date()
    var addedDate: Date = Date()
    var placeRaw: String = "fridge"
    /// Empty until the person picks a type; the name decides until then.
    var kindRaw: String = ""
    var statusRaw: String = "active"
    var finishedDate: Date?

    init(name: String, emoji: String, expiryDate: Date, place: StoragePlace) {
        self.name = name
        self.emoji = emoji
        self.expiryDate = Calendar.current.startOfDay(for: expiryDate)
        self.addedDate = .now
        self.placeRaw = place.rawValue
    }

    var place: StoragePlace {
        get { StoragePlace(rawValue: placeRaw) ?? .fridge }
        set { placeRaw = newValue.rawValue }
    }

    var kind: FoodKind { FoodKind(rawValue: kindRaw) ?? .guess(for: name) }

    var status: FoodStatus { FoodStatus(rawValue: statusRaw) ?? .active }

    func setStatus(_ status: FoodStatus) {
        statusRaw = status.rawValue
        finishedDate = status == .active ? nil : .now
    }

    func daysLeft(from now: Date = .now) -> Int {
        Calendar.current.daysBetween(now, expiryDate)
    }
}

enum EmojiGuesser {
    private static let table: [(String, String)] = [
        ("pineapple", "🍍"), ("ice cream", "🍨"), ("peanut butter", "🥜"), ("eggplant", "🍆"),
        ("milk", "🥛"), ("yogurt", "🥣"), ("yoghurt", "🥣"), ("curd", "🥣"), ("cheese", "🧀"), ("paneer", "🧀"),
        ("butter", "🧈"), ("egg", "🥚"), ("bread", "🍞"), ("chicken", "🍗"), ("bacon", "🥓"), ("meat", "🥩"),
        ("beef", "🥩"), ("fish", "🐟"), ("salmon", "🐟"), ("shrimp", "🦐"), ("apple", "🍎"), ("banana", "🍌"),
        ("strawberr", "🍓"), ("blueberr", "🫐"), ("grape", "🍇"), ("orange", "🍊"), ("lemon", "🍋"),
        ("mango", "🥭"), ("avocado", "🥑"), ("tomato", "🍅"), ("potato", "🥔"), ("carrot", "🥕"),
        ("broccoli", "🥦"), ("spinach", "🥬"), ("lettuce", "🥬"), ("salad", "🥗"), ("cucumber", "🥒"),
        ("onion", "🧅"), ("pepper", "🫑"), ("mushroom", "🍄"), ("corn", "🌽"), ("rice", "🍚"),
        ("pasta", "🍝"), ("noodle", "🍜"), ("soup", "🍲"), ("pizza", "🍕"), ("juice", "🧃"),
        ("chocolate", "🍫"), ("cookie", "🍪"), ("biscuit", "🍪"), ("cake", "🍰"), ("honey", "🍯"), ("tofu", "🧊")
    ]
    static func emoji(for name: String) -> String {
        let lower = name.lowercased()
        return table.first { lower.contains($0.0) }?.1 ?? "🍽️"
    }
}
