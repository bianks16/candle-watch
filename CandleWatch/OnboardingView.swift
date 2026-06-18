//
//  OnboardingView.swift
//  CandleWatch
//
//  Four interactive onboarding screens, each with a distinct gesture:
//   O1 Species     — tap-to-select cards with a glow burst
//   O2 Set Batch   — drag a circular dial to set the egg count + pick a date
//   O3 Candling    — CoreMotion tilt parallax over the day markers
//   O4 Egg Color   — long-press to reveal candling difficulty
//
//  Choices configure the app; finishing seeds the first batch. All looping
//  animation state is reset in onDisappear.
//

import SwiftUI
import CoreMotion

// MARK: - Parallax motion helper

final class ParallaxMotion: ObservableObject {
    @Published var roll: Double = 0
    @Published var pitch: Double = 0
    private let mgr = CMMotionManager()

    func start() {
        guard mgr.isDeviceMotionAvailable, !mgr.isDeviceMotionActive else { return }
        mgr.deviceMotionUpdateInterval = 1.0 / 30.0
        mgr.startDeviceMotionUpdates(to: .main) { [weak self] motion, _ in
            guard let self = self, let m = motion else { return }
            self.roll = m.attitude.roll
            self.pitch = m.attitude.pitch
        }
    }
    func stop() {
        mgr.stopDeviceMotionUpdates()
        roll = 0; pitch = 0
    }
}

// MARK: - Onboarding container

struct OnboardingView: View {
    @EnvironmentObject private var data: AppData
    @EnvironmentObject private var settings: AppSettings
    @EnvironmentObject private var notifications: NotificationManager
    @Environment(\.palette) private var p

    @State private var page = 0
    @State private var species: Species = .chicken
    @State private var useStandardDays = true
    @State private var customDays: [Int] = [7, 14, 18]
    @State private var setDate = Date()
    @State private var eggCount = 12
    @State private var eggColor: EggColor = .brown

    private let pageCount = 4

    var body: some View {
        ZStack {
            ScreenBackground()

            VStack(spacing: 0) {
                // Top bar: dots + skip
                HStack {
                    HStack(spacing: 7) {
                        ForEach(0..<pageCount, id: \.self) { i in
                            Capsule()
                                .fill(i == page ? p.gold : p.textMuted.opacity(0.4))
                                .frame(width: i == page ? 22 : 7, height: 7)
                        }
                    }
                    Spacer()
                    Button(action: { Haptics.tap(); finish(seedBatch: false) }) {
                        Text("Skip").font(AppFont.headline(15)).foregroundColor(p.textSecondary)
                    }
                }
                .padding(.horizontal, 22)
                .padding(.top, 14)

                TabView(selection: $page) {
                    SpeciesStep(species: $species,
                                onPickStandard: applyStandardDays)
                        .tag(0)
                    BatchStep(setDate: $setDate, eggCount: $eggCount)
                        .tag(1)
                    CandlingStep(species: species,
                                 useStandardDays: $useStandardDays,
                                 customDays: $customDays)
                        .tag(2)
                    EggColorStep(eggColor: $eggColor)
                        .tag(3)
                }
                .tabViewStyle(PageTabViewStyle(indexDisplayMode: .never))

                // Bottom nav
                HStack(spacing: 14) {
                    if page > 0 {
                        SecondaryButton(title: "Back", icon: "chevron.left") {
                            withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) { page -= 1 }
                        }
                    }
                    PrimaryButton(title: nextTitle, icon: page == pageCount - 1 ? "flashlight.on.fill" : "chevron.right") {
                        if page < pageCount - 1 {
                            withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) { page += 1 }
                        } else {
                            finish(seedBatch: true)
                        }
                    }
                }
                .padding(.horizontal, 22)
                .padding(.bottom, 18)
            }
        }
        .onAppear {
            species = settings.defaultSpecies
            customDays = species.defaultCandlingDays
        }
    }

    private var nextTitle: String {
        switch page {
        case 0: return "Set Species"
        case 1: return "Set Batch"
        case 2: return "Set Checks"
        default: return "Start Candling"
        }
    }

    private func applyStandardDays() {
        customDays = species.defaultCandlingDays
    }

    private func finish(seedBatch: Bool) {
        // Persist chosen defaults
        settings.defaultSpecies = species
        settings.defaultEggColor = eggColor
        settings.defaultCandlingDays = useStandardDays ? species.defaultCandlingDays : customDays.sorted()
        settings.onboardSetDate = setDate
        settings.onboardEggCount = eggCount

        if seedBatch {
            let days = useStandardDays ? species.defaultCandlingDays : customDays.sorted()
            let batch = Batch(name: "Batch 1",
                              species: species,
                              setDate: setDate,
                              eggCount: eggCount,
                              candlingDays: days,
                              eggColor: eggColor)
            data.addBatch(batch, settings: settings, notifications: notifications)
        }
        notifications.requestAuthorization()
        withAnimation(.easeInOut(duration: 0.4)) {
            settings.hasCompletedOnboarding = true
        }
    }
}

// MARK: - O1 Species (tap + glow burst)

private struct SpeciesStep: View {
    @Environment(\.palette) private var p
    @Binding var species: Species
    var onPickStandard: () -> Void

    @State private var burst = false

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                StepHeader(icon: "bird.fill",
                           title: "Which bird?",
                           subtitle: "Sets the incubation length and your candling checkpoints.")

                ZStack {
                    Circle()
                        .stroke(p.gold.opacity(0.5), lineWidth: 2)
                        .scaleEffect(burst ? 1.8 : 0.5)
                        .opacity(burst ? 0 : 0.8)
                        .frame(width: 90, height: 90)
                    Text(species.emoji).font(.system(size: 54))
                        .scaleEffect(burst ? 1.12 : 1)
                }
                .frame(height: 110)

                Text("\(species.incubationDays) days · lockdown day \(species.lockdownDay)")
                    .font(AppFont.headline(15)).foregroundColor(p.gold)

                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                    ForEach(Species.allCases) { s in
                        SpeciesCard(species: s, selected: s == species) {
                            species = s
                            onPickStandard()
                            triggerBurst()
                        }
                    }
                }
                .padding(.horizontal, 22)

                Text("Tap a card to choose — it bursts to confirm.")
                    .font(AppFont.body(12)).foregroundColor(p.textMuted)
            }
            .padding(.vertical, 12)
        }
    }

    private func triggerBurst() {
        Haptics.soft()
        burst = false
        withAnimation(.easeOut(duration: 0.55)) { burst = true }
    }
}

private struct SpeciesCard: View {
    @Environment(\.palette) private var p
    let species: Species
    let selected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Text(species.emoji).font(.system(size: 30))
                VStack(alignment: .leading, spacing: 2) {
                    Text(species.label).font(AppFont.headline(16)).foregroundColor(p.textPrimary)
                    Text("\(species.incubationDays) days").font(AppFont.body(12)).foregroundColor(p.textSecondary)
                }
                Spacer()
            }
            .padding(14)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(selected ? p.gold.opacity(0.16) : p.card)
                    .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .stroke(selected ? p.gold : p.border, lineWidth: selected ? 2 : 1))
            )
        }
        .buttonStyle(PlainButtonStyle())
    }
}

// MARK: - O2 Set Batch (drag dial)

private struct BatchStep: View {
    @Environment(\.palette) private var p
    @Binding var setDate: Date
    @Binding var eggCount: Int

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                StepHeader(icon: "tray.and.arrow.down.fill",
                           title: "Set the batch",
                           subtitle: "Day 0 is the day you set the eggs. Drag the dial to set how many.")

                CountDial(count: $eggCount)
                    .frame(width: 220, height: 220)

                Text("Drag around the dial — \(eggCount) eggs")
                    .font(AppFont.body(13)).foregroundColor(p.textMuted)

                Card {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Set date").font(AppFont.headline(14)).foregroundColor(p.textSecondary)
                        DatePicker("", selection: $setDate, displayedComponents: .date)
                            .labelsHidden()
                            .accentColor(p.gold)
                    }
                }
                .padding(.horizontal, 22)
            }
            .padding(.vertical, 12)
        }
    }
}

private struct CountDial: View {
    @Environment(\.palette) private var p
    @Binding var count: Int
    private let minV = 1
    private let maxV = 60

    var body: some View {
        GeometryReader { geo in
            let frac = Double(count - minV) / Double(maxV - minV)
            ZStack {
                Circle().stroke(p.bgSoft, lineWidth: 16)
                Circle()
                    .trim(from: 0, to: CGFloat(0.75 * frac))
                    .stroke(p.goldGradient, style: StrokeStyle(lineWidth: 16, lineCap: .round))
                    .rotationEffect(.degrees(135))

                // Knob
                knob(in: geo.size, frac: frac)

                VStack(spacing: 2) {
                    Text("\(count)").font(AppFont.display(46)).foregroundColor(p.textPrimary)
                    Text("eggs").font(AppFont.body(14)).foregroundColor(p.textSecondary)
                }
            }
            .contentShape(Circle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { v in update(location: v.location, size: geo.size) }
            )
        }
    }

    private func knob(in size: CGSize, frac: Double) -> some View {
        let radius = Double(min(size.width, size.height)) / 2 - 8
        let angle = (135.0 + 270.0 * frac) * Double.pi / 180
        let x = CGFloat(Double(size.width) / 2 + cos(angle) * radius)
        let y = CGFloat(Double(size.height) / 2 + sin(angle) * radius)
        return Circle()
            .fill(p.goldHi)
            .frame(width: 26, height: 26)
            .glow(p.gold, radius: 8, opacity: 0.7)
            .position(x: x, y: y)
    }

    private func update(location: CGPoint, size: CGSize) {
        let cx = Double(size.width) / 2, cy = Double(size.height) / 2
        let dx = Double(location.x) - cx, dy = Double(location.y) - cy
        var a = atan2(dy, dx) * 180 / Double.pi
        if a < 0 { a += 360 }
        var r = a - 135
        if r < 0 { r += 360 }
        if r > 270 { r = (r > 315) ? 0 : 270 }
        let frac = r / 270
        let newCount = minV + Int((frac * Double(maxV - minV)).rounded())
        if newCount != count {
            Haptics.tap()
            count = min(maxV, max(minV, newCount))
        }
    }
}

// MARK: - O3 Candling days (tilt parallax)

private struct CandlingStep: View {
    @Environment(\.palette) private var p
    let species: Species
    @Binding var useStandardDays: Bool
    @Binding var customDays: [Int]

    @StateObject private var motion = ParallaxMotion()

    private var days: [Int] { useStandardDays ? species.defaultCandlingDays : customDays.sorted() }

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                StepHeader(icon: "calendar.badge.clock",
                           title: "Candling days",
                           subtitle: "Tilt your phone — the checkpoints drift. Use standard points or set your own.")

                // Parallax day markers
                ZStack {
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .fill(p.card)
                        .overlay(RoundedRectangle(cornerRadius: 20).stroke(p.border, lineWidth: 1))
                    HStack(spacing: 14) {
                        ForEach(Array(days.enumerated()), id: \.offset) { idx, day in
                            DayBadge(day: day)
                                .offset(x: CGFloat(motion.roll) * CGFloat(14 + idx * 6),
                                        y: CGFloat(motion.pitch) * CGFloat(8 + idx * 4))
                        }
                    }
                }
                .frame(height: 130)
                .padding(.horizontal, 22)

                // Standard / custom toggle
                Card {
                    VStack(alignment: .leading, spacing: 14) {
                        Toggle(isOn: $useStandardDays.animation()) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Standard points").font(AppFont.headline(15)).foregroundColor(p.textPrimary)
                                Text("Days \(species.defaultCandlingDays.map(String.init).joined(separator: " / "))")
                                    .font(AppFont.body(12)).foregroundColor(p.textSecondary)
                            }
                        }
                        .toggleStyle(SwitchToggleStyle(tint: p.gold))

                        if !useStandardDays {
                            Divider().background(p.divider)
                            CustomDaysEditor(days: $customDays, maxDay: species.incubationDays)
                        }
                    }
                }
                .padding(.horizontal, 22)
            }
            .padding(.vertical, 12)
        }
        .onAppear { motion.start() }
        .onDisappear { motion.stop() }
    }
}

private struct DayBadge: View {
    @Environment(\.palette) private var p
    let day: Int
    var body: some View {
        VStack(spacing: 4) {
            Text("Day").font(AppFont.body(11)).foregroundColor(p.textSecondary)
            Text("\(day)").font(AppFont.title(26)).foregroundColor(p.gold)
        }
        .frame(width: 64, height: 80)
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(p.bgSoft))
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(p.gold.opacity(0.4), lineWidth: 1))
        .glow(p.gold, radius: 10, opacity: 0.3)
    }
}

private struct CustomDaysEditor: View {
    @Environment(\.palette) private var p
    @Binding var days: [Int]
    let maxDay: Int
    @State private var newDay = 10

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Your checkpoints").font(AppFont.headline(13)).foregroundColor(p.textSecondary)
            if days.isEmpty {
                Text("No days yet — add one below.").font(AppFont.body(12)).foregroundColor(p.textMuted)
            } else {
                FlowChips(days: days) { d in
                    days.removeAll { $0 == d }
                }
            }
            HStack {
                StepperRow(label: "Add day", value: $newDay, range: 1...max(1, maxDay - 1))
            }
            ChipButton(title: "Add checkpoint", icon: "plus") {
                if !days.contains(newDay) { days.append(newDay); days.sort() }
            }
        }
    }
}

private struct FlowChips: View {
    @Environment(\.palette) private var p
    let days: [Int]
    let onRemove: (Int) -> Void
    var body: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 70))], spacing: 8) {
            ForEach(days, id: \.self) { d in
                Button(action: { Haptics.tap(); onRemove(d) }) {
                    HStack(spacing: 4) {
                        Text("Day \(d)").font(AppFont.headline(13))
                        Image(systemName: "xmark.circle.fill").font(.system(size: 11))
                    }
                    .foregroundColor(p.gold)
                    .padding(.horizontal, 10).padding(.vertical, 7)
                    .background(Capsule().fill(p.gold.opacity(0.15)))
                }
                .buttonStyle(PlainButtonStyle())
            }
        }
    }
}

// MARK: - O4 Egg color (long press)

private struct EggColorStep: View {
    @Environment(\.palette) private var p
    @Binding var eggColor: EggColor
    @State private var revealed: EggColor? = nil

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                StepHeader(icon: "circle.righthalf.filled",
                           title: "Shell colour",
                           subtitle: "Darker shells are harder to candle. Long-press a card to see the difficulty.")

                EggDiagramView(showVessels: true, showEmbryo: true,
                               airCellPercent: 10,
                               glow: glowFor(eggColor))
                    .frame(width: 150, height: 200)

                VStack(spacing: 12) {
                    ForEach(EggColor.allCases) { c in
                        EggColorCard(color: c,
                                     selected: c == eggColor,
                                     revealed: revealed == c) {
                            eggColor = c
                        } onReveal: {
                            withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
                                revealed = (revealed == c) ? nil : c
                            }
                        }
                    }
                }
                .padding(.horizontal, 22)
            }
            .padding(.vertical, 12)
        }
    }

    private func glowFor(_ c: EggColor) -> Double {
        switch c {
        case .light: return 1.0
        case .brown: return 0.75
        case .dark:  return 0.5
        }
    }
}

private struct EggColorCard: View {
    @Environment(\.palette) private var p
    let color: EggColor
    let selected: Bool
    let revealed: Bool
    let onTap: () -> Void
    let onReveal: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 12) {
                Circle()
                    .fill(swatch)
                    .frame(width: 30, height: 30)
                    .overlay(Circle().stroke(p.border, lineWidth: 1))
                Text(color.label).font(AppFont.headline(16)).foregroundColor(p.textPrimary)
                Spacer()
                ForEach(0..<3, id: \.self) { i in
                    Image(systemName: "flashlight.on.fill")
                        .font(.system(size: 11))
                        .foregroundColor(i < color.difficulty ? p.warn : p.textMuted.opacity(0.3))
                }
            }
            if revealed {
                Text(color.difficultyNote)
                    .font(AppFont.body(13)).foregroundColor(p.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                Text("Long-press to see difficulty").font(AppFont.body(11)).foregroundColor(p.textMuted)
            }
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(selected ? p.gold.opacity(0.14) : p.card)
                .overlay(RoundedRectangle(cornerRadius: 16).stroke(selected ? p.gold : p.border, lineWidth: selected ? 2 : 1))
        )
        .contentShape(Rectangle())
        .onTapGesture { Haptics.tap(); onTap() }
        .onLongPressGesture(minimumDuration: 0.35) { Haptics.soft(); onReveal() }
    }

    private var swatch: Color {
        switch color {
        case .light: return Color(hex: "#F3E4C5")
        case .brown: return Color(hex: "#B07A45")
        case .dark:  return Color(hex: "#5C4326")
        }
    }
}

// MARK: - Shared step header

private struct StepHeader: View {
    @Environment(\.palette) private var p
    let icon: String
    let title: String
    let subtitle: String

    var body: some View {
        VStack(spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 30, weight: .semibold))
                .foregroundColor(p.gold)
                .frame(width: 64, height: 64)
                .background(Circle().fill(p.gold.opacity(0.14)))
            Text(title).font(AppFont.display(28)).foregroundColor(p.textPrimary)
            Text(subtitle)
                .font(AppFont.body(14)).foregroundColor(p.textSecondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 28)
        }
        .padding(.top, 8)
    }
}
