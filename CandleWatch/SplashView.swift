//
//  SplashView.swift
//  CandleWatch
//
//  Thematic splash: a candling lamp warms an egg in the dark, the blood-vessel
//  network draws on as "life inside the shell" appears, embers drift up, and the
//  title springs in — then the egg scales up and the screen dissolves into the app.
//
//  A single coordinator Timer drives the staged sequence; every looping
//  animation is reset in onDisappear so nothing leaks into the main app.
//

import SwiftUI

struct SplashView: View {
    @Binding var isActive: Bool
    @Environment(\.palette) private var p

    // Loop / stage flags
    @State private var isVisible = true
    @State private var bgIn = false
    @State private var glowPulse = false
    @State private var emberUp = false
    @State private var vesselProgress: CGFloat = 0
    @State private var logoIn = false
    @State private var exiting = false

    // Single coordinator
    @State private var timer: Timer?
    @State private var ticks = 0

    private let embers: [Ember] = Ember.makeSet()

    var body: some View {
        ZStack {
            // Layer 1 — background gradient + slow radial breathe
            p.bgGradient.ignoresSafeArea()
            RadialGradient(colors: [p.gold.opacity(0.18), Color.clear],
                           center: .center, startRadius: 10, endRadius: 360)
                .scaleEffect(glowPulse ? 1.12 : 0.9)
                .opacity(bgIn ? 1 : 0)
                .ignoresSafeArea()

            // Layer 2 — drifting embers
            GeometryReader { geo in
                ZStack {
                    ForEach(embers.indices, id: \.self) { i in
                        let e = embers[i]
                        Circle()
                            .fill(p.goldHi.opacity(0.7))
                            .frame(width: e.size, height: e.size)
                            .position(x: e.x * geo.size.width,
                                      y: geo.size.height * 0.7)
                            .offset(y: emberUp ? -e.drift * 6 : e.drift)
                            .opacity(emberUp ? 0 : 0.8)
                            .animation(
                                Animation.easeOut(duration: 3.2)
                                    .repeatForever(autoreverses: false)
                                    .delay(e.delay),
                                value: emberUp)
                    }
                }
            }
            .opacity(bgIn ? 1 : 0)

            // Layer 3 — the candled egg
            VStack(spacing: 26) {
                EggDiagramView(showVessels: true,
                               showEmbryo: vesselProgress > 0.4,
                               airCellPercent: 10,
                               glow: glowPulse ? 1.0 : 0.7,
                               vesselProgress: vesselProgress)
                    .frame(width: 180, height: 240)
                    .scaleEffect(exiting ? 1.5 : (bgIn ? 1 : 0.7))
                    .opacity(exiting ? 0 : 1)

                // Foreground — title + tagline
                VStack(spacing: 8) {
                    Text("Candle Watch")
                        .font(AppFont.display(34))
                        .foregroundColor(p.textPrimary)
                    Text("See the life inside the shell.")
                        .font(AppFont.body(15))
                        .foregroundColor(p.gold)
                }
                .opacity(logoIn && !exiting ? 1 : 0)
                .offset(y: logoIn ? 0 : 18)
            }
        }
        .onAppear { start() }
        .onDisappear { teardown() }
    }

    // MARK: - Coordinator

    private func start() {
        isVisible = true
        withAnimation(.easeOut(duration: 0.6)) { bgIn = true }
        withAnimation(.easeInOut(duration: 1.6).repeatForever(autoreverses: true)) { glowPulse = true }
        emberUp = true

        let t = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { _ in
            advance()
        }
        RunLoop.main.add(t, forMode: .common)
        timer = t
    }

    private func advance() {
        guard isVisible else { return }
        ticks += 1
        switch ticks {
        case 6: // 0.6s — vessels draw on
            withAnimation(.easeInOut(duration: 1.1)) { vesselProgress = 1 }
        case 14: // 1.4s — title springs in
            withAnimation(.spring(response: 0.55, dampingFraction: 0.7)) { logoIn = true }
        case 26: // 2.6s — designed exit
            withAnimation(.easeIn(duration: 0.5)) { exiting = true }
        case 31: // 3.1s — hand off to the app
            withAnimation(.easeInOut(duration: 0.35)) { isActive = false }
            teardown()
        default:
            break
        }
    }

    private func teardown() {
        timer?.invalidate()
        timer = nil
        // Reset loop state so nothing animates in the background.
        isVisible = false
        glowPulse = false
        emberUp = false
    }
}

private struct Ember {
    let x: CGFloat
    let delay: Double
    let size: CGFloat
    let drift: CGFloat

    static func makeSet() -> [Ember] {
        var result: [Ember] = []
        for i in 0..<16 {
            let x: CGFloat = CGFloat((i * 53) % 100) / 100.0
            let delay: Double = Double(i % 8) * 0.18
            let size: CGFloat = CGFloat(3 + (i % 4) * 2)
            let drift: CGFloat = CGFloat(12 + (i % 5) * 10)
            result.append(Ember(x: x, delay: delay, size: size, drift: drift))
        }
        return result
    }
}
