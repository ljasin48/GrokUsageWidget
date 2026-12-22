import SwiftUI

enum UsageTheme {
    static let blue = Color(red: 0.04, green: 0.42, blue: 1.0)
    static let usageGreen = Color(red: 0.20, green: 0.72, blue: 0.38)
    static let usageYellow = Color(red: 0.95, green: 0.75, blue: 0.16)
    static let usageRed = Color(red: 0.90, green: 0.24, blue: 0.28)
    static let segments: [Color] = [
        usageGreen,
        blue,
        Color(red: 0.62, green: 0.32, blue: 0.86),
        usageRed
    ]

    static func totalUsageColor(_ percent: Double) -> Color {
        if percent < 50 { return usageGreen }
        if percent < 80 { return usageYellow }
        return usageRed
    }

    static func segmentColor(at index: Int) -> Color {
        segments[index % segments.count]
    }

    static func background(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? Color(red: 0.07, green: 0.07, blue: 0.08) : Color.white
    }

    static func track(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? Color.white.opacity(0.14) : Color(red: 0.90, green: 0.90, blue: 0.92)
    }

    static func primaryText(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? Color.white : Color.black
    }

    static func secondaryText(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? Color.white.opacity(0.62) : Color(red: 0.45, green: 0.45, blue: 0.48)
    }
}
