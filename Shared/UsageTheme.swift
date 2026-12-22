import SwiftUI

enum UsageTheme {
    static let blue = Color(red: 0.04, green: 0.42, blue: 1.0)
    static let blues: [Color] = [
        Color(red: 0.04, green: 0.42, blue: 1.0),
        Color(red: 0.22, green: 0.55, blue: 1.0),
        Color(red: 0.42, green: 0.66, blue: 1.0),
        Color(red: 0.62, green: 0.78, blue: 1.0),
        Color(red: 0.78, green: 0.88, blue: 1.0)
    ]

    static func segmentColor(at index: Int) -> Color {
        blues[min(index, blues.count - 1)]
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
