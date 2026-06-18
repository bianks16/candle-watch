//
//  Theme.swift
//  CandleWatch
//
//  Color system, palettes (dark "candling lamp" + light parchment),
//  theme selection, typography, and palette environment injection.
//  iOS 14 safe — no .tracking/.kerning, no AnyShapeStyle.
//

import SwiftUI

// MARK: - Color(hex:)

extension Color {
    init(hex: String) {
        let raw = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var value: UInt64 = 0
        Scanner(string: raw).scanHexInt64(&value)
        let r, g, b, a: Double
        switch raw.count {
        case 8: // RRGGBBAA
            r = Double((value & 0xFF00_0000) >> 24) / 255
            g = Double((value & 0x00FF_0000) >> 16) / 255
            b = Double((value & 0x0000_FF00) >> 8) / 255
            a = Double(value & 0x0000_00FF) / 255
        default: // RRGGBB
            r = Double((value & 0xFF0000) >> 16) / 255
            g = Double((value & 0x00FF00) >> 8) / 255
            b = Double(value & 0x0000FF) / 255
            a = 1
        }
        self.init(.sRGB, red: r, green: g, blue: b, opacity: a)
    }
}

// MARK: - Palette tokens

struct Palette {
    // Backgrounds
    let bg: Color
    let bgDeep: Color
    let bgSoft: Color
    // Surfaces
    let card: Color
    let cardHover: Color
    let border: Color
    let divider: Color
    // Accents
    let gold: Color          // primary — candling lamp light
    let goldActive: Color
    let goldHi: Color
    let orange: Color        // development
    let orangeHi: Color
    let red: Color           // clear / quitter / cull
    let redHi: Color
    let green: Color         // life / normal
    let greenHi: Color
    let warn: Color          // attention (air cell)
    // Text
    let textPrimary: Color
    let textSecondary: Color
    let textMuted: Color
    // On-button text
    let onGold: Color
    let onSecondary: Color
    let onRed: Color
    // Is this the dark scheme?
    let isDark: Bool

    /// Dark "candling in the dark" — the dominant theme from the spec.
    static let dark = Palette(
        bg: Color(hex: "#1A1206"),
        bgDeep: Color(hex: "#120C04"),
        bgSoft: Color(hex: "#251A0C"),
        card: Color(hex: "#281C0E"),
        cardHover: Color(hex: "#342513"),
        border: Color(hex: "#463420"),
        divider: Color(hex: "#FFCD78").opacity(0.10),
        gold: Color(hex: "#F0A91F"),
        goldActive: Color(hex: "#D08E10"),
        goldHi: Color(hex: "#FFCB5C"),
        orange: Color(hex: "#F0802A"),
        orangeHi: Color(hex: "#FBA862"),
        red: Color(hex: "#E5484D"),
        redHi: Color(hex: "#F58A8D"),
        green: Color(hex: "#5FB372"),
        greenHi: Color(hex: "#86D198"),
        warn: Color(hex: "#F5B400"),
        textPrimary: Color(hex: "#F5E8CE"),
        textSecondary: Color(hex: "#C8B088"),
        textMuted: Color(hex: "#897556"),
        onGold: Color(hex: "#1A1206"),
        onSecondary: Color(hex: "#F5E6C8"),
        onRed: Color(hex: "#FFFFFF"),
        isDark: true
    )

    /// Light warm parchment — complementary so the theme switch is real.
    static let light = Palette(
        bg: Color(hex: "#FBF3E2"),
        bgDeep: Color(hex: "#F1E6CC"),
        bgSoft: Color(hex: "#FFFBF1"),
        card: Color(hex: "#FFFFFF"),
        cardHover: Color(hex: "#FBF3E2"),
        border: Color(hex: "#E7D8B7"),
        divider: Color(hex: "#B8923E").opacity(0.16),
        gold: Color(hex: "#C8890C"),
        goldActive: Color(hex: "#A9720A"),
        goldHi: Color(hex: "#E2A82E"),
        orange: Color(hex: "#E06A1A"),
        orangeHi: Color(hex: "#F0802A"),
        red: Color(hex: "#D23A3F"),
        redHi: Color(hex: "#E5484D"),
        green: Color(hex: "#3E9A57"),
        greenHi: Color(hex: "#5FB372"),
        warn: Color(hex: "#C98A00"),
        textPrimary: Color(hex: "#33260F"),
        textSecondary: Color(hex: "#6E5A33"),
        textMuted: Color(hex: "#A2895C"),
        onGold: Color(hex: "#FFFBF1"),
        onSecondary: Color(hex: "#4A3514"),
        onRed: Color(hex: "#FFFFFF"),
        isDark: false
    )

    // MARK: Gradients
    var bgGradient: LinearGradient {
        LinearGradient(colors: [bg, bgDeep], startPoint: .top, endPoint: .bottom)
    }
    var goldGradient: LinearGradient {
        LinearGradient(colors: [goldHi, gold], startPoint: .topLeading, endPoint: .bottomTrailing)
    }
    var orangeGradient: LinearGradient {
        LinearGradient(colors: [orangeHi, orange], startPoint: .topLeading, endPoint: .bottomTrailing)
    }
    /// Warm amber glow used behind the candled egg.
    var lampGlow: RadialGradient {
        RadialGradient(
            colors: [gold.opacity(0.55), orange.opacity(0.28), Color.clear],
            center: .center, startRadius: 2, endRadius: 220
        )
    }

    func statusColor(_ status: EggClassification) -> Color {
        switch status {
        case .developing: return green
        case .clear:      return red
        case .quitter:    return red
        case .pending:    return gold
        }
    }
}

// MARK: - AppTheme selection

enum AppTheme: String, CaseIterable, Identifiable {
    case system, dark, light
    var id: String { rawValue }
    var label: String {
        switch self {
        case .system: return "System"
        case .dark:   return "Dark"
        case .light:  return "Light"
        }
    }
    var icon: String {
        switch self {
        case .system: return "circle.lefthalf.filled"
        case .dark:   return "moon.stars.fill"
        case .light:  return "sun.max.fill"
        }
    }
    /// nil = follow the system setting
    var colorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .dark:   return .dark
        case .light:  return .light
        }
    }
}

// MARK: - Typography (rounded system, iOS 14 safe)

enum AppFont {
    static func rounded(_ size: CGFloat, _ weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight, design: .rounded)
    }
    static func display(_ size: CGFloat = 34) -> Font { rounded(size, .heavy) }
    static func title(_ size: CGFloat = 22) -> Font { rounded(size, .bold) }
    static func headline(_ size: CGFloat = 17) -> Font { rounded(size, .semibold) }
    static func body(_ size: CGFloat = 15) -> Font { rounded(size, .regular) }
    static func mono(_ size: CGFloat = 15, _ weight: Font.Weight = .semibold) -> Font {
        .system(size: size, weight: weight, design: .monospaced)
    }
}

// MARK: - Palette environment injection

private struct PaletteKey: EnvironmentKey {
    static let defaultValue: Palette = .dark
}

extension EnvironmentValues {
    var palette: Palette {
        get { self[PaletteKey.self] }
        set { self[PaletteKey.self] = newValue }
    }
}

extension View {
    /// Inject the correct palette for the resolved color scheme.
    func paletteFor(_ scheme: ColorScheme) -> some View {
        environment(\.palette, scheme == .dark ? .dark : .light)
    }
}
