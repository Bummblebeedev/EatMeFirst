import SwiftUI
import SwiftData

@MainActor
enum AppStore {
    static let container: ModelContainer = {
        #if DEBUG
        let demo = ProcessInfo.processInfo.arguments.contains("-demoData")
        #else
        let demo = false
        #endif
        do {
            let container = try ModelContainer(for: FoodItem.self,
                                               configurations: ModelConfiguration(isStoredInMemoryOnly: demo))
            #if DEBUG
            if demo { seed(container.mainContext) }
            #endif
            return container
        } catch {
            fatalError("Could not open the food database: \(error)")
        }
    }()

    #if DEBUG
    private static func seed(_ context: ModelContext) {
        let foods: [(String, Int, StoragePlace)] = [
            ("Spinach", -1, .fridge), ("Whole Milk", 0, .fridge), ("Strawberries", 1, .fridge),
            ("Chicken Breast", 2, .fridge), ("Greek Yogurt", 5, .fridge), ("Sourdough Bread", 6, .pantry),
            ("Chocolate Cake", 4, .fridge), ("Cheddar Cheese", 18, .fridge), ("Ice Cream", 90, .freezer)]
        for (name, days, place) in foods {
            context.insert(FoodItem(name: name, emoji: EmojiGuesser.emoji(for: name),
                                    expiryDate: Calendar.current.date(byAdding: .day, value: days, to: .now)!, place: place))
        }
        for (name, status) in [("Eggs", FoodStatus.eaten), ("Avocado", .eaten), ("Bananas", .eaten), ("Lettuce", .wasted)] {
            let item = FoodItem(name: name, emoji: EmojiGuesser.emoji(for: name), expiryDate: .now, place: .fridge)
            item.setStatus(status)
            context.insert(item)
        }
    }
    #endif
}

@main
struct EatMeFirstApp: App {
    var body: some Scene {
        WindowGroup { RootView() }
            .modelContainer(AppStore.container)
    }
}
