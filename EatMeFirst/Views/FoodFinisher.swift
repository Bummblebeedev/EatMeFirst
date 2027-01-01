import SwiftUI

/// Marks food as eaten or wasted, and remembers the last one so it can be undone.
@MainActor @Observable
final class FoodFinisher {
    static let shared = FoodFinisher()
    struct Last: Equatable { let id = UUID(); let item: FoodItem; let status: FoodStatus }
    private(set) var last: Last?

    func finish(_ item: FoodItem, as status: FoodStatus) {
        UINotificationFeedbackGenerator().notificationOccurred(status == .eaten ? .success : .warning)
        withAnimation(.smooth) {
            item.setStatus(status)
            last = Last(item: item, status: status)
        }
    }

    func undo() {
        guard let item = last?.item else { return }
        withAnimation(.smooth) {
            // The food may have been deleted from History in the meantime.
            if item.modelContext != nil && !item.isDeleted { item.setStatus(.active) }
            last = nil
        }
    }

    func dismiss() { withAnimation(.smooth) { last = nil } }
}

/// Round tick on every food: one tap means "I ate this".
struct EatenButton: View {
    let item: FoodItem
    var large = false

    var body: some View {
        Button { FoodFinisher.shared.finish(item, as: .eaten) } label: {
            Image(systemName: "checkmark")
                .font(large ? .title3.bold() : .subheadline.bold())
                .frame(width: large ? 52 : 44, height: large ? 52 : 44)
                .contentShape(.circle)
                .glassEffect(.regular.interactive(), in: .circle)
        }
        .buttonStyle(.borderless)
        .tint(.primary)
        .accessibilityLabel("Mark \(item.name) as eaten")
    }
}

private struct UndoBanner: ViewModifier {
    private let finisher = FoodFinisher.shared

    func body(content: Content) -> some View {
        content.overlay(alignment: .bottom) {
            if let last = finisher.last, last.item.modelContext != nil {
                HStack(spacing: 12) {
                    Text("\(last.item.emoji) \(last.item.name) \(last.status == .eaten ? "eaten" : "wasted")")
                        .font(.subheadline.weight(.medium)).lineLimit(1)
                    Spacer(minLength: 8)
                    Button("Undo") { finisher.undo() }.font(.subheadline.bold())
                }
                .padding(.horizontal, 20).padding(.vertical, 14)
                .glassEffect(.regular, in: .capsule)
                .padding(.horizontal, 20).padding(.bottom, 10)
                .transition(.move(edge: .bottom).combined(with: .opacity))
                .task(id: last.id) {
                    try? await Task.sleep(for: .seconds(5))
                    if !Task.isCancelled { finisher.dismiss() }
                }
            }
        }
    }
}

extension View {
    func undoBanner() -> some View { modifier(UndoBanner()) }
}
