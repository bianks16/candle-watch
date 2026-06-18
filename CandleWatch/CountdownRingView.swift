//
//  CountdownRingView.swift
//  CandleWatch
//
//  Circular incubation-progress ring with a lockdown marker. The progress
//  arc uses an AngularGradient masked by a trimmed Circle (iOS 14 safe).
//

import SwiftUI

struct CountdownRingView: View {
    @Environment(\.palette) private var p

    let progress: Double        // 0…1
    let lockdownFraction: Double // 0…1 — where lockdown sits on the ring
    let centerTop: String       // big number
    let centerBottom: String    // caption
    var lineWidth: CGFloat = 14

    var body: some View {
        ZStack {
            // Track
            Circle()
                .stroke(p.bgSoft, lineWidth: lineWidth)

            // Progress arc — gradient masked by a trimmed circle
            AngularGradient(
                gradient: Gradient(colors: [p.orange, p.gold, p.goldHi]),
                center: .center,
                startAngle: .degrees(-90),
                endAngle: .degrees(-90 + 360))
                .mask(
                    Circle()
                        .trim(from: 0, to: CGFloat(min(1, max(0.001, progress))))
                        .stroke(style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                )

            // Lockdown marker
            LockdownTick(fraction: lockdownFraction, lineWidth: lineWidth)
                .stroke(p.warn, style: StrokeStyle(lineWidth: 2.5, lineCap: .round))

            // Center label
            VStack(spacing: 2) {
                Text(centerTop)
                    .font(AppFont.display(34))
                    .foregroundColor(p.textPrimary)
                Text(centerBottom)
                    .font(AppFont.body(12))
                    .foregroundColor(p.textSecondary)
                    .multilineTextAlignment(.center)
            }
            .padding(.horizontal, 10)
        }
    }
}

/// A short radial tick mark at a given fraction around the ring.
private struct LockdownTick: Shape {
    var fraction: Double
    var lineWidth: CGFloat
    func path(in rect: CGRect) -> Path {
        let angle = Angle.degrees(-90 + 360 * fraction).radians
        let cx = Double(rect.midX), cy = Double(rect.midY)
        let radius = Double(min(rect.width, rect.height)) / 2
        let inner = radius - Double(lineWidth)
        let outer = radius + 2
        var p = Path()
        p.move(to: CGPoint(x: CGFloat(cx + cos(angle) * inner), y: CGFloat(cy + sin(angle) * inner)))
        p.addLine(to: CGPoint(x: CGFloat(cx + cos(angle) * outer), y: CGFloat(cy + sin(angle) * outer)))
        return p
    }
}
