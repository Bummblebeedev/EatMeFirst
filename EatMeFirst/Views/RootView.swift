import SwiftUI
import SwiftData
import WidgetKit

enum AppTab: String { case kitchen, impact, settings, search }

/// What the add sheet should open with.
struct NewFood: Identifiable { let id = UUID(); var startScanning: Bool }

struct RootView: View {
    @AppStorage("theme") private var theme: AppTheme = .mono
    @AppStorage("appearance") private var appearance: Appearance = .system
    @AppStorage("remindersEnabled") private var remindersEnabled = true
    @AppStorage("reminderMinutes") private var reminderMinutes = 540
    @Environment(\.scenePhase) private var scenePhase
    @Query private var items: [FoodItem]
    @State private var tab = AppTab(rawValue: UserDefaults.standard.string(forKey: "startTab") ?? "") ?? .kitchen
    @State private var newFood: NewFood?

    /// Changes whenever anything that affects reminders changes.
    private var reminderKey: [String] {
        items.filter { $0.status == .active }.map { "\($0.name)|\($0.expiryDate.timeIntervalSince1970)" }.sorted()
            + ["\(remindersEnabled)", "\(reminderMinutes)"]
    }

    private var widgetFoods: [SharedFood] {
        items.filter { $0.status == .active }
            .map { SharedFood(name: $0.name, emoji: $0.emoji, expiry: $0.expiryDate) }
            .sorted { ($0.expiry, $0.name) < ($1.expiry, $1.name) }
    }

    var body: some View {
        TabView(selection: $tab) {
            Tab("Kitchen", systemImage: "refrigerator.fill", value: AppTab.kitchen) {
                KitchenView { newFood = NewFood(startScanning: false) }
            }
            Tab("Impact", systemImage: "leaf.fill", value: AppTab.impact) { ImpactView() }
            Tab("Settings", systemImage: "gearshape.fill", value: AppTab.settings) { SettingsView() }
            Tab(value: AppTab.search, role: .search) { SearchView() }
        }
        .tabBarMinimizeBehavior(.onScrollDown)
        .tabViewBottomAccessory {
            Button { newFood = NewFood(startScanning: true) } label: {
                Label("Scan a Date", systemImage: "text.viewfinder")
                    .font(.headline)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .contentShape(.rect)
            }
            .buttonStyle(.plain)
        }
        .sheet(item: $newFood) { FoodEditor(item: nil, startScanning: $0.startScanning) }
        #if DEBUG
        .onAppear { if ProcessInfo.processInfo.arguments.contains("-openEditor") { newFood = NewFood(startScanning: true) } }
        .task {
            guard ProcessInfo.processInfo.arguments.contains("-demoEaten") else { return }
            try? await Task.sleep(for: .seconds(1))
            if let food = items.first(where: { $0.name == "Whole Milk" }) { FoodFinisher.shared.finish(food, as: .eaten) }
        }
        #endif
        .tint(theme.accent)
        .preferredColorScheme(appearance.scheme)
        .onChange(of: reminderKey, initial: true) { ReminderScheduler.refresh(items: items) }
        .onChange(of: widgetFoods, initial: true) {
            WidgetStore.save(widgetFoods)
            WidgetCenter.shared.reloadAllTimelines()
        }
        .onChange(of: scenePhase) { if scenePhase == .active { ReminderScheduler.refresh(items: items) } }
    }
}
