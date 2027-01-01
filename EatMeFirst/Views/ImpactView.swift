import SwiftData
import SwiftUI

struct ImpactView: View {
    @AppStorage("theme") private var theme: AppTheme = .mono
    @Query(filter: #Predicate<FoodItem> { $0.statusRaw != "active" }, sort: \FoodItem.finishedDate, order: .reverse)
    private var finished: [FoodItem]
    @Environment(\.modelContext) private var context

    var body: some View {
        let eaten = finished.filter { $0.status == .eaten }.count
        let share = finished.isEmpty ? 0 : Double(eaten) / Double(finished.count)
        NavigationStack {
            List {
                if !finished.isEmpty {
                    VStack(spacing: 20) {
                        ZStack {
                            Circle().stroke(.primary.opacity(0.1), lineWidth: 20)
                            Circle().trim(from: 0, to: share)
                                .stroke(theme.accent, style: StrokeStyle(lineWidth: 20, lineCap: .round))
                                .rotationEffect(.degrees(-90))
                            VStack {
                                Text(share, format: .percent.precision(.fractionLength(0)))
                                    .font(.system(.largeTitle, design: .rounded, weight: .bold))
                                Text("eaten").foregroundStyle(.secondary)
                            }
                        }
                        .frame(width: 180, height: 180)
                        .accessibilityElement(children: .combine)
                        HStack {
                            stat(eaten, "Eaten", "checkmark.circle.fill", theme.accent)
                            stat(finished.count - eaten, "Wasted", "trash.fill", .secondary)
                        }
                    }
                    .padding(24)
                    .frame(maxWidth: .infinity)
                    .glassCard(radius: 32)
                    .plainRow()

                    Section {
                        ForEach(finished) { item in
                            HStack(spacing: 14) {
                                Text(item.emoji).font(.title).accessibilityHidden(true)
                                VStack(alignment: .leading) {
                                    Text(item.name).font(.headline)
                                    Text(item.status == .eaten ? "Eaten" : "Wasted").font(.subheadline).foregroundStyle(.secondary)
                                }
                                Spacer()
                                Button("Put Back", systemImage: "arrow.uturn.backward") {
                                    withAnimation(.smooth) { item.setStatus(.active) }
                                }
                                .labelStyle(.iconOnly).buttonStyle(.glass).buttonBorderShape(.circle)
                            }
                            .padding(.horizontal, 18).padding(.vertical, 10)
                            .glassCard()
                            .swipeActions { Button("Delete", systemImage: "trash", role: .destructive) { context.delete(item) } }
                            .plainRow()
                        }
                    } header: { Text("History").font(.headline).foregroundStyle(.primary).textCase(nil) }
                }
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
            .background { ThemeBackdrop() }
            .overlay {
                if finished.isEmpty {
                    ContentUnavailableView("No History Yet", systemImage: "leaf",
                                           description: Text("Swipe right on food when you've eaten it."))
                }
            }
            .navigationTitle("Impact")
        }
    }

    private func stat(_ value: Int, _ title: String, _ symbol: String, _ color: Color) -> some View {
        VStack(spacing: 4) {
            Image(systemName: symbol).foregroundStyle(color)
            Text(value, format: .number).font(.system(.title, design: .rounded, weight: .bold)).contentTransition(.numericText())
            Text(title).font(.subheadline).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
    }
}
