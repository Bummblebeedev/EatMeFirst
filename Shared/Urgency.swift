import SwiftUI

enum Urgency: Int, CaseIterable, Identifiable {
    case expired, soon, week, later
    var id: Int { rawValue }

    init(daysLeft: Int) {
        switch daysLeft {
        case ..<0: self = .expired
        case 0...2: self = .soon
        case 3...7: self = .week
        default: self = .later
        }
    }

    var title: String {
        switch self {
        case .expired: "Past Date"
        case .soon: "Eat First"
        case .week: "This Week"
        case .later: "Later"
        }
    }

    static func label(daysLeft: Int) -> String {
        switch daysLeft {
        case ..<(-1): "\(-daysLeft) days ago"
        case -1: "Yesterday"
        case 0: "Today"
        case 1: "Tomorrow"
        default: "\(daysLeft) days"
        }
    }
}

extension Urgency {
    var color: Color {
        switch self {
        case .expired: .adaptive(light: 0xC23B2A, dark: 0xFF8370)
        case .soon: .adaptive(light: 0xC77700, dark: 0xF0A83C)
        case .week: Color(.systemGray)
        case .later: Color(.systemGray3)
        }
    }
    var symbol: String {
        switch self {
        case .expired: "exclamationmark.triangle.fill"
        case .soon: "flame.fill"
        case .week: "calendar"
        case .later: "leaf.fill"
        }
    }
}

extension Color {
    static func adaptive(light: UInt32, dark: UInt32) -> Color {
        Color(UIColor { traits in
            let hex = traits.userInterfaceStyle == .dark ? dark : light
            return UIColor(red: CGFloat(hex >> 16 & 0xFF) / 255, green: CGFloat(hex >> 8 & 0xFF) / 255,
                           blue: CGFloat(hex & 0xFF) / 255, alpha: 1)
        })
    }
}
