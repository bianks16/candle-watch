//
//  Components.swift
//  CandleWatch
//
//  Custom, theme-aware component library: buttons, cards, pills, stat tiles,
//  section headers, fields, plus haptics and a warm-glow modifier.
//

import SwiftUI

// MARK: - Haptics

enum Haptics {
    static func tap() {
        let g = UIImpactFeedbackGenerator(style: .light)
        g.impactOccurred()
    }
    static func soft() {
        let g = UIImpactFeedbackGenerator(style: .soft)
        g.impactOccurred()
    }
    static func success() {
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }
    static func warning() {
        UINotificationFeedbackGenerator().notificationOccurred(.warning)
    }
}

// MARK: - Warm glow

struct GlowModifier: ViewModifier {
    var color: Color
    var radius: CGFloat = 16
    var opacity: Double = 0.5
    func body(content: Content) -> some View {
        content.shadow(color: color.opacity(opacity), radius: radius)
    }
}
extension View {
    func glow(_ color: Color, radius: CGFloat = 16, opacity: Double = 0.5) -> some View {
        modifier(GlowModifier(color: color, radius: radius, opacity: opacity))
    }
}

// MARK: - Buttons

struct PrimaryButton: View {
    @Environment(\.palette) private var p
    let title: String
    var icon: String? = nil
    var enabled: Bool = true
    let action: () -> Void

    @State private var pressed = false

    var body: some View {
        Button(action: {
            guard enabled else { return }
            Haptics.tap()
            action()
        }) {
            HStack(spacing: 8) {
                if let icon = icon { Image(systemName: icon) }
                Text(title)
            }
            .font(AppFont.headline(16))
            .foregroundColor(p.onGold)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 15)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(p.goldGradient)
            )
            .opacity(enabled ? 1 : 0.4)
            .scaleEffect(pressed ? 0.97 : 1)
            .glow(p.gold, radius: 14, opacity: enabled ? 0.45 : 0)
        }
        .buttonStyle(PlainButtonStyle())
        .disabled(!enabled)
        .pressAction(onChange: { pressed = $0 })
    }
}

struct SecondaryButton: View {
    @Environment(\.palette) private var p
    let title: String
    var icon: String? = nil
    let action: () -> Void
    @State private var pressed = false

    var body: some View {
        Button(action: { Haptics.tap(); action() }) {
            HStack(spacing: 8) {
                if let icon = icon { Image(systemName: icon) }
                Text(title)
            }
            .font(AppFont.headline(16))
            .foregroundColor(p.onSecondary)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 15)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(p.card)
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .stroke(p.border, lineWidth: 1)
                    )
            )
            .scaleEffect(pressed ? 0.97 : 1)
        }
        .buttonStyle(PlainButtonStyle())
        .pressAction(onChange: { pressed = $0 })
    }
}

struct CullButton: View {
    @Environment(\.palette) private var p
    let title: String
    var icon: String? = "trash.fill"
    let action: () -> Void
    @State private var pressed = false

    var body: some View {
        Button(action: { Haptics.warning(); action() }) {
            HStack(spacing: 8) {
                if let icon = icon { Image(systemName: icon) }
                Text(title)
            }
            .font(AppFont.headline(16))
            .foregroundColor(p.onRed)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 15)
            .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(p.red))
            .scaleEffect(pressed ? 0.97 : 1)
        }
        .buttonStyle(PlainButtonStyle())
        .pressAction(onChange: { pressed = $0 })
    }
}

/// Small pill-shaped chip button used in toolbars / option rows.
struct ChipButton: View {
    @Environment(\.palette) private var p
    let title: String
    var icon: String? = nil
    var tint: Color? = nil
    let action: () -> Void

    var body: some View {
        Button(action: { Haptics.tap(); action() }) {
            HStack(spacing: 6) {
                if let icon = icon { Image(systemName: icon) }
                Text(title)
            }
            .font(AppFont.headline(14))
            .foregroundColor(tint ?? p.gold)
            .padding(.horizontal, 14)
            .padding(.vertical, 9)
            .background(
                Capsule().fill((tint ?? p.gold).opacity(0.14))
            )
        }
        .buttonStyle(PlainButtonStyle())
    }
}

// MARK: - Press detection (iOS 14 safe)

struct PressActions: ViewModifier {
    var onChange: (Bool) -> Void
    func body(content: Content) -> some View {
        content.simultaneousGesture(
            DragGesture(minimumDistance: 0)
                .onChanged { _ in onChange(true) }
                .onEnded { _ in onChange(false) }
        )
    }
}
extension View {
    func pressAction(onChange: @escaping (Bool) -> Void) -> some View {
        modifier(PressActions(onChange: onChange))
    }
}

// MARK: - Card

struct Card<Content: View>: View {
    @Environment(\.palette) private var p
    var padding: CGFloat = 16
    @ViewBuilder var content: () -> Content

    var body: some View {
        content()
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(p.card)
                    .overlay(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .stroke(p.border, lineWidth: 1)
                    )
            )
    }
}

// MARK: - Status pill

struct StatusPill: View {
    @Environment(\.palette) private var p
    let text: String
    let color: Color
    var icon: String? = nil

    var body: some View {
        HStack(spacing: 5) {
            if let icon = icon { Image(systemName: icon).font(.system(size: 11, weight: .bold)) }
            Text(text).font(AppFont.headline(12))
        }
        .foregroundColor(color)
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .background(Capsule().fill(color.opacity(0.16)))
    }
}

// MARK: - Section header

struct SectionHeader: View {
    @Environment(\.palette) private var p
    let title: String
    var subtitle: String? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(AppFont.headline(13))
                .foregroundColor(p.gold)
            if let subtitle = subtitle {
                Text(subtitle)
                    .font(AppFont.body(12))
                    .foregroundColor(p.textMuted)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: - Stat tile

struct StatTile: View {
    @Environment(\.palette) private var p
    let value: String
    let label: String
    var color: Color? = nil
    var icon: String? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            if let icon = icon {
                Image(systemName: icon)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(color ?? p.gold)
            }
            Text(value)
                .font(AppFont.title(22))
                .foregroundColor(color ?? p.textPrimary)
            Text(label)
                .font(AppFont.body(12))
                .foregroundColor(p.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(p.bgSoft)
                .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(p.border, lineWidth: 1))
        )
    }
}

// MARK: - Labeled text field

struct LabeledField: View {
    @Environment(\.palette) private var p
    let label: String
    var placeholder: String = ""
    @Binding var text: String
    var keyboard: UIKeyboardType = .default

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label).font(AppFont.headline(13)).foregroundColor(p.textSecondary)
            TextField(placeholder, text: $text)
                .font(AppFont.body(16))
                .foregroundColor(p.textPrimary)
                .keyboardType(keyboard)
                .padding(12)
                .background(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(p.bgSoft)
                        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(p.border, lineWidth: 1))
                )
        }
    }
}

// MARK: - Stepper row

struct StepperRow: View {
    @Environment(\.palette) private var p
    let label: String
    @Binding var value: Int
    var range: ClosedRange<Int> = 1...500
    var step: Int = 1

    var body: some View {
        HStack {
            Text(label).font(AppFont.body(15)).foregroundColor(p.textPrimary)
            Spacer()
            HStack(spacing: 16) {
                stepButton("minus") {
                    value = max(range.lowerBound, value - step)
                }
                Text("\(value)")
                    .font(AppFont.mono(17))
                    .foregroundColor(p.gold)
                    .frame(minWidth: 44)
                stepButton("plus") {
                    value = min(range.upperBound, value + step)
                }
            }
        }
    }

    private func stepButton(_ icon: String, _ action: @escaping () -> Void) -> some View {
        Button(action: { Haptics.tap(); action() }) {
            Image(systemName: icon)
                .font(.system(size: 14, weight: .bold))
                .foregroundColor(p.onGold)
                .frame(width: 32, height: 32)
                .background(Circle().fill(p.gold))
        }
        .buttonStyle(PlainButtonStyle())
    }
}

// MARK: - Empty state

struct EmptyHint: View {
    @Environment(\.palette) private var p
    let icon: String
    let title: String
    let message: String

    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 38, weight: .regular))
                .foregroundColor(p.gold.opacity(0.7))
            Text(title).font(AppFont.title(18)).foregroundColor(p.textPrimary)
            Text(message)
                .font(AppFont.body(14))
                .foregroundColor(p.textSecondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 40)
        .padding(.horizontal, 24)
    }
}

// MARK: - Screen background

struct ScreenBackground: View {
    @Environment(\.palette) private var p
    var body: some View {
        p.bgGradient.ignoresSafeArea()
    }
}
