import Foundation
import UserNotifications

/// One grouped notification per day, which also stays below iOS's 64 pending limit.
@MainActor
enum ReminderScheduler {
    struct Food { var name: String; var expiry: Date }
    struct Reminder: Equatable { var fireDate: Date; var title: String; var body: String }

    private static var current: Task<Void, Never>?

    nonisolated static func plan(foods: [Food], minutes: Int, now: Date = .now,
                                 calendar: Calendar = .current) -> [Reminder] {
        let today = calendar.startOfDay(for: now)
        return (0..<60).compactMap { offset -> Reminder? in
            guard let day = calendar.date(byAdding: .day, value: offset, to: today),
                  let next = calendar.date(byAdding: .day, value: 1, to: day),
                  let fire = calendar.date(bySettingHour: minutes / 60, minute: minutes % 60, second: 0, of: day),
                  fire > now else { return nil }
            let dueToday = foods.filter { calendar.isDate($0.expiry, inSameDayAs: day) }.map(\.name)
            let dueNext = foods.filter { calendar.isDate($0.expiry, inSameDayAs: next) }.map(\.name)
            guard !(dueToday + dueNext).isEmpty else { return nil }
            var lines: [String] = []
            if !dueToday.isEmpty { lines.append("Today: " + dueToday.formatted(.list(type: .and))) }
            if !dueNext.isEmpty { lines.append("Tomorrow: " + dueNext.formatted(.list(type: .and))) }
            return Reminder(fireDate: fire, title: "Eat Me First", body: lines.joined(separator: "\n"))
        }
    }

    static func requestPermission() async -> Bool {
        (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge])) ?? false
    }

    static func refresh(items: [FoodItem]) {
        let defaults = UserDefaults.standard
        let enabled = defaults.object(forKey: "remindersEnabled") as? Bool ?? true
        let minutes = defaults.object(forKey: "reminderMinutes") as? Int ?? 540
        let foods = items.filter { $0.status == .active }.map { Food(name: $0.name, expiry: $0.expiryDate) }
        let reminders = enabled ? plan(foods: foods, minutes: minutes) : []
        let previous = current
        previous?.cancel()
        current = Task {
            await previous?.value
            guard !Task.isCancelled else { return }
            let center = UNUserNotificationCenter.current()
            center.removeAllPendingNotificationRequests()
            for reminder in reminders {
                guard !Task.isCancelled else { return }
                let content = UNMutableNotificationContent()
                content.title = reminder.title
                content.body = reminder.body
                content.sound = .default
                let parts = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: reminder.fireDate)
                let trigger = UNCalendarNotificationTrigger(dateMatching: parts, repeats: false)
                try? await center.add(UNNotificationRequest(identifier: "day-\(parts.year!)-\(parts.month!)-\(parts.day!)",
                                                            content: content, trigger: trigger))
            }
        }
    }
}
