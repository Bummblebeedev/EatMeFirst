import SwiftUI
import WidgetKit

struct SmallFoodWidget: View {
    let foods: [SharedFood]
    let now: Date

    var body: some View {
        if let food = foods.first {
            let days = food.daysLeft(from: now)
            VStack(alignment: .leading, spacing: 2) {
                HStack(alignment: .top) {
                    Text(food.emoji).font(.system(size: 44))
                    Spacer()
                    Circle().fill(Urgency(daysLeft: days).color).frame(width: 10, height: 10).widgetAccentable()
                }
                Spacer(minLength: 4)
                Text(food.name).font(.subheadline.weight(.medium)).foregroundStyle(.secondary).lineLimit(1)
                Text(Urgency.label(daysLeft: days))
                    .font(.system(.title2, design: .rounded, weight: .bold)).lineLimit(1).minimumScaleFactor(0.7)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            .accessibilityElement(children: .combine)
        } else { EmptyFoodWidget() }
    }
}

struct ListFoodWidget: View {
    let foods: [SharedFood]
    let now: Date
    let limit: Int

    var body: some View {
        if foods.isEmpty { EmptyFoodWidget() } else {
            VStack(alignment: .leading, spacing: 8) {
                Text("Eat First").font(.headline).widgetAccentable()
                ForEach(Array(foods.prefix(limit).enumerated()), id: \.offset) { _, food in
                    let days = food.daysLeft(from: now)
                    HStack(spacing: 8) {
                        Text(food.emoji)
                        Text(food.name).lineLimit(1)
                        Spacer(minLength: 8)
                        Circle().fill(Urgency(daysLeft: days).color).frame(width: 7, height: 7)
                        Text(Urgency.label(daysLeft: days)).fontWeight(.semibold).lineLimit(1)
                    }
                    .font(.subheadline)
                    .accessibilityElement(children: .combine)
                }
                Spacer(minLength: 0)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
    }
}

struct EmptyFoodWidget: View {
    var body: some View {
        VStack(spacing: 6) {
            Image(systemName: "checkmark.circle").font(.title)
            Text("Nothing due").font(.subheadline.weight(.medium))
        }
        .foregroundStyle(.secondary)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

struct CircularFoodWidget: View {
    let foods: [SharedFood]
    let now: Date

    var body: some View {
        ZStack {
            AccessoryWidgetBackground()
            if let food = foods.first {
                let days = food.daysLeft(from: now)
                VStack(spacing: 0) {
                    Image(systemName: "fork.knife").font(.caption2)
                    Text(days == 0 ? "Today" : "\(days)d")
                        .font(.system(.headline, design: .rounded)).lineLimit(1).minimumScaleFactor(0.6)
                }
                .padding(6)
                .widgetAccentable()
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(food.name), \(Urgency.label(daysLeft: days))")
            } else {
                Image(systemName: "checkmark").font(.title3).accessibilityLabel("Nothing due")
            }
        }
    }
}

struct RectangularFoodWidget: View {
    let foods: [SharedFood]
    let now: Date

    var body: some View {
        VStack(alignment: .leading, spacing: 1) {
            Label("Eat First", systemImage: "fork.knife").font(.caption.weight(.semibold)).widgetAccentable()
            if foods.isEmpty { Text("Nothing due") }
            ForEach(Array(foods.prefix(2).enumerated()), id: \.offset) { _, food in
                HStack(spacing: 4) {
                    Text(food.name).lineLimit(1)
                    Spacer(minLength: 4)
                    Text(Urgency.label(daysLeft: food.daysLeft(from: now))).fontWeight(.semibold).lineLimit(1).fixedSize()
                }
            }
        }
        .font(.subheadline)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    }
}
