import SwiftUI
import WidgetKit

struct FoodEntry: TimelineEntry {
    let date: Date
    let foods: [SharedFood]
}

struct FoodProvider: TimelineProvider {
    private var samples: [SharedFood] {
        [("Milk", "🥛", 0), ("Strawberries", "🍓", 1), ("Chicken", "🍗", 2), ("Yogurt", "🥣", 5)].map {
            SharedFood(name: $0.0, emoji: $0.1, expiry: Calendar.current.date(byAdding: .day, value: $0.2, to: .now)!)
        }
    }

    private func entry(_ foods: [SharedFood], at date: Date) -> FoodEntry {
        FoodEntry(date: date, foods: WidgetStore.upcoming(foods, now: date))
    }

    func placeholder(in context: Context) -> FoodEntry { entry(samples, at: .now) }

    func getSnapshot(in context: Context, completion: @escaping (FoodEntry) -> Void) {
        let saved = WidgetStore.load()
        completion(entry(context.isPreview && saved.isEmpty ? samples : saved, at: .now))
    }

    /// One entry per day, so the countdown rolls over at midnight without opening the app.
    func getTimeline(in context: Context, completion: @escaping (Timeline<FoodEntry>) -> Void) {
        let foods = WidgetStore.load()
        let today = Calendar.current.startOfDay(for: .now)
        let midnights = (1...7).compactMap { Calendar.current.date(byAdding: .day, value: $0, to: today) }
        completion(Timeline(entries: ([.now] + midnights).map { entry(foods, at: $0) }, policy: .atEnd))
    }
}

struct FoodWidgetView: View {
    let entry: FoodEntry
    @Environment(\.widgetFamily) private var family

    var body: some View {
        switch family {
        case .accessoryCircular: CircularFoodWidget(foods: entry.foods, now: entry.date)
        case .accessoryRectangular: RectangularFoodWidget(foods: entry.foods, now: entry.date)
        case .accessoryInline:
            if let food = entry.foods.first {
                Label("\(food.name): \(Urgency.label(daysLeft: food.daysLeft(from: entry.date)))", systemImage: "fork.knife")
            } else { Label("Nothing due", systemImage: "checkmark") }
        case .systemMedium: ListFoodWidget(foods: entry.foods, now: entry.date, limit: 3)
        case .systemLarge: ListFoodWidget(foods: entry.foods, now: entry.date, limit: 9)
        default: SmallFoodWidget(foods: entry.foods, now: entry.date)
        }
    }
}

@main
struct EatFirstWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "EatFirst", provider: FoodProvider()) {
            FoodWidgetView(entry: $0).containerBackground(Color(.secondarySystemGroupedBackground), for: .widget)
        }
        .configurationDisplayName("Eat First")
        .description("See which food to eat next.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge, .accessoryCircular, .accessoryRectangular, .accessoryInline])
    }
}
