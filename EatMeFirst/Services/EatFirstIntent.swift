import AppIntents
import SwiftData

struct EatFirstIntent: AppIntent {
    static let title: LocalizedStringResource = "What Should I Eat First?"
    static let description = IntentDescription("Tells you which food reaches its date soonest.")

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        let today = Calendar.current.startOfDay(for: .now)
        var query = FetchDescriptor<FoodItem>(
            predicate: #Predicate { $0.statusRaw == "active" && $0.expiryDate >= today },
            sortBy: [SortDescriptor(\.expiryDate)])
        query.fetchLimit = 3
        let items = try AppStore.container.mainContext.fetch(query)
        guard !items.isEmpty else { return .result(dialog: "Nothing is coming up in your kitchen.") }
        let names = items.map { "\($0.name) (\(Urgency.label(daysLeft: $0.daysLeft()).lowercased()))" }
        return .result(dialog: "Eat these first: \(names.formatted(.list(type: .and))).")
    }
}

struct EatMeFirstShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(intent: EatFirstIntent(),
                    phrases: ["What's first in \(.applicationName)", "Ask \(.applicationName) what to eat"],
                    shortTitle: "What to Eat First", systemImageName: "fork.knife")
    }
}
