import SwiftUI
import SwiftData

struct KitchenView: View {
    var onAdd: () -> Void
    @Query(filter: #Predicate<FoodItem> { $0.statusRaw == "active" }, sort: \FoodItem.expiryDate)
    private var items: [FoodItem]
    @Environment(\.scenePhase) private var scenePhase
    @AppStorage("sort") private var sort: FoodSort = .date
    @State private var place: StoragePlace?
    @State private var kind: FoodKind?
    @State private var now = Date.now
    @State private var editing: FoodItem?

    private var visible: [FoodItem] { items.filter { (place == nil || $0.place == place) && (kind == nil || $0.kind == kind) } }
    private var hero: FoodItem? { sort != .date ? nil : visible.first { $0.daysLeft(from: now) >= 0 } }

    var body: some View {
        NavigationStack {
            List {
                if !items.isEmpty {
                    placePicker.plainRow()
                    if let hero {
                        HeroCard(item: hero, now: now) { editing = hero }
                            .foodActions(hero)
                            .plainRow()
                    }
                }
                ForEach(sort.groups(visible.filter { $0 !== hero }, now: now)) { group in
                    Section {
                        ForEach(group.items) { item in
                            FoodRow(item: item, now: now) { editing = item }
                                .foodActions(item)
                                .plainRow()
                        }
                    } header: {
                        Label(group.title, systemImage: group.symbol)
                            .font(.headline)
                            .foregroundStyle(.primary)
                            .textCase(nil)
                    }
                }
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
            .background { ThemeBackdrop() }
            .overlay { if visible.isEmpty { emptyState } }
            .undoBanner()
            .navigationTitle("Kitchen")
            .toolbar {
                ToolbarItem(placement: .primaryAction) { sortMenu }
                ToolbarSpacer(.fixed, placement: .primaryAction)
                ToolbarItem(placement: .primaryAction) {
                    Button("Add Food", systemImage: "plus", action: onAdd).prominentGlass()
                }
            }
            .animation(.smooth, value: visible.map(\.persistentModelID))
            .animation(.smooth, value: sort)
            .sensoryFeedback(.selection, trigger: sort)
            .sheet(item: $editing) { FoodEditor(item: $0, startScanning: false) }
            .onChange(of: scenePhase) { if scenePhase == .active { now = .now } }
            .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged).receive(on: RunLoop.main)) { _ in
                now = .now
            }
        }
    }

    private var sortMenu: some View {
        Menu("Sort and Filter", systemImage: kind == nil ? "line.3.horizontal.decrease" : "line.3.horizontal.decrease.circle.fill") {
            Picker("Sort By", selection: $sort) {
                ForEach(FoodSort.allCases) { Label($0.title, systemImage: $0.symbol).tag($0) }
            }
            .pickerStyle(.inline)
            Picker("Show", selection: $kind) {
                Text("All Types").tag(FoodKind?.none)
                ForEach(FoodKind.allCases) { Label($0.title, systemImage: $0.symbol).tag(FoodKind?.some($0)) }
            }
            .pickerStyle(.inline)
        }
    }

    private var placePicker: some View {
        Picker("Place", selection: $place) {
            Text("All").tag(StoragePlace?.none)
            ForEach(StoragePlace.allCases) { Text($0.title).tag(StoragePlace?.some($0)) }
        }
        .pickerStyle(.segmented)
    }

    private var emptyState: some View {
        ContentUnavailableView {
            Label(items.isEmpty ? "Your Kitchen Is Empty" : "Nothing Here", systemImage: "refrigerator")
        } description: {
            Text(items.isEmpty ? "Scan a date on a package and you'll know what to eat first." : "No food matches this place and type.")
        } actions: {
            if items.isEmpty { Button("Add Food", action: onAdd).prominentGlass().controlSize(.large) }
        }
    }
}

struct HeroCard: View {
    let item: FoodItem
    let now: Date
    var onOpen: () -> Void
    @ScaledMetric private var emojiSize = 64.0

    var body: some View {
        let days = item.daysLeft(from: now)
        let urgency = Urgency(daysLeft: days)
        HStack(spacing: 12) {
            Button(action: onOpen) {
                HStack(spacing: 18) {
                    Text(item.emoji).font(.system(size: emojiSize)).accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 4) {
                        HStack(spacing: 6) { Image(systemName: urgency.symbol); Text("Eat Me First") }
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.secondary)
                        Text(item.name).font(.title2.bold()).lineLimit(2)
                        Text(Urgency.label(daysLeft: days))
                            .font(.system(.largeTitle, design: .rounded, weight: .bold))
                            .lineLimit(1).minimumScaleFactor(0.6)
                            .contentTransition(.numericText())
                    }
                    Spacer(minLength: 0)
                }
                .contentShape(.rect)
                .accessibilityElement(children: .combine)
            }
            .buttonStyle(.plain)
            EatenButton(item: item, large: true)
        }
        .padding(22)
        .glassCard(radius: 32)
    }
}

struct FoodRow: View {
    let item: FoodItem
    let now: Date
    var onOpen: () -> Void

    var body: some View {
        let days = item.daysLeft(from: now)
        let urgency = Urgency(daysLeft: days)
        HStack(spacing: 12) {
            Button(action: onOpen) {
                HStack(spacing: 14) {
                    Text(item.emoji).font(.largeTitle).accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(item.name).font(.headline).lineLimit(2)
                        HStack(spacing: 6) {
                            Circle().fill(urgency.color).frame(width: 8, height: 8)
                            Text(Urgency.label(daysLeft: days)).fontWeight(.semibold).monospacedDigit()
                            Text("\(item.place.title) · \(item.kind.title)").foregroundStyle(.secondary)
                        }
                        .font(.subheadline)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                    }
                    Spacer(minLength: 0)
                }
                .contentShape(.rect)
                .accessibilityElement(children: .combine)
            }
            .buttonStyle(.plain)
            EatenButton(item: item)
        }
        .padding(.leading, 18).padding(.trailing, 12).padding(.vertical, 12)
        .glassCard()
    }
}

private struct FoodActions: ViewModifier {
    let item: FoodItem
    @Environment(\.modelContext) private var context

    func body(content: Content) -> some View {
        content
            .swipeActions(edge: .leading, allowsFullSwipe: true) {
                Button("Eaten", systemImage: "checkmark") { finish(.eaten) }.tint(.green)
            }
            .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                Button("Wasted", systemImage: "trash") { finish(.wasted) }.tint(.orange)
            }
            .contextMenu {
                Button("Eaten", systemImage: "checkmark") { finish(.eaten) }
                Button("Wasted", systemImage: "trash") { finish(.wasted) }
                Divider()
                Button("Delete", systemImage: "xmark", role: .destructive) { context.delete(item) }
            }
    }

    private func finish(_ status: FoodStatus) {
        FoodFinisher.shared.finish(item, as: status)
    }
}

extension View {
    func foodActions(_ item: FoodItem) -> some View { modifier(FoodActions(item: item)) }
    func plainRow() -> some View {
        listRowBackground(Color.clear).listRowSeparator(.hidden)
            .listRowInsets(EdgeInsets(top: 5, leading: 16, bottom: 5, trailing: 16))
    }
}

struct SearchView: View {
    @Query(filter: #Predicate<FoodItem> { $0.statusRaw == "active" }, sort: \FoodItem.expiryDate)
    private var items: [FoodItem]
    @State private var text = ""
    @State private var editing: FoodItem?

    var body: some View {
        let results = items.filter { text.isEmpty || $0.name.localizedStandardContains(text) }
        NavigationStack {
            List(results) { item in
                FoodRow(item: item, now: .now) { editing = item }
                    .foodActions(item).plainRow()
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
            .background { ThemeBackdrop() }
            .overlay { if results.isEmpty { ContentUnavailableView.search(text: text) } }
            .undoBanner()
            .navigationTitle("Search")
            .searchable(text: $text, prompt: "Find food")
            .sheet(item: $editing) { FoodEditor(item: $0, startScanning: false) }
        }
    }
}
