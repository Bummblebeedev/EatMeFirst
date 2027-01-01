import SwiftUI

/// Accent color only. Backgrounds always stay plain white or black.
enum AppTheme: String, CaseIterable, Identifiable {
    case mono, tomato, olive, navy, mustard
    var id: String { rawValue }
    var title: String { rawValue.capitalized }

    var accent: Color {
        switch self {
        case .mono: Color(.label)
        case .tomato: .adaptive(light: 0xC23B2A, dark: 0xFF8370)
        case .olive: .adaptive(light: 0x5B682C, dark: 0xB9C77E)
        case .navy: .adaptive(light: 0x28487A, dark: 0x93B4E6)
        case .mustard: .adaptive(light: 0x86600C, dark: 0xE4B650)
        }
    }

    /// Text and icons drawn on top of the accent.
    var onAccent: Color { Color(.systemBackground) }
}

enum Appearance: String, CaseIterable, Identifiable {
    case system, light, dark
    var id: String { rawValue }
    var title: String { self == .system ? "Automatic" : rawValue.capitalized }
    var scheme: ColorScheme? {
        switch self {
        case .system: nil
        case .light: .light
        case .dark: .dark
        }
    }
}

struct ThemeBackdrop: View {
    var body: some View { Color(.systemGroupedBackground).ignoresSafeArea().accessibilityHidden(true) }
}

private struct ProminentGlass: ViewModifier {
    @AppStorage("theme") private var theme: AppTheme = .mono
    func body(content: Content) -> some View {
        content.buttonStyle(.glassProminent).tint(theme.accent).foregroundStyle(theme.onAccent)
    }
}

extension View {
    func prominentGlass() -> some View { modifier(ProminentGlass()) }

    func glassCard(tint: Color? = nil, radius: CGFloat = 26) -> some View {
        glassEffect(.regular.tint(tint?.opacity(0.18)), in: .rect(cornerRadius: radius))
    }
}
