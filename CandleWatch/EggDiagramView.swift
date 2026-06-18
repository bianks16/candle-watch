//
//  EggDiagramView.swift
//  CandleWatch
//
//  The app's signature visual: an egg held to a candling lamp — amber glow,
//  embryo silhouette, branching blood-vessel network, and an air-cell contour.
//  Parametric so it can show different development stages. iOS 14 safe.
//

import SwiftUI

// MARK: - Egg silhouette (blunt end at top, pointed at bottom)

struct EggShape: Shape {
    func path(in rect: CGRect) -> Path {
        let w = rect.width, h = rect.height
        let cx = rect.midX
        var p = Path()
        p.move(to: CGPoint(x: cx, y: h))
        p.addCurve(to: CGPoint(x: w, y: h * 0.55),
                   control1: CGPoint(x: cx + w * 0.30, y: h),
                   control2: CGPoint(x: w, y: h * 0.80))
        p.addCurve(to: CGPoint(x: cx, y: 0),
                   control1: CGPoint(x: w, y: h * 0.18),
                   control2: CGPoint(x: cx + w * 0.34, y: 0))
        p.addCurve(to: CGPoint(x: 0, y: h * 0.55),
                   control1: CGPoint(x: cx - w * 0.34, y: 0),
                   control2: CGPoint(x: 0, y: h * 0.18))
        p.addCurve(to: CGPoint(x: cx, y: h),
                   control1: CGPoint(x: 0, y: h * 0.80),
                   control2: CGPoint(x: cx - w * 0.30, y: h))
        p.closeSubpath()
        return p
    }
}

// MARK: - Air-cell contour (arc near the blunt top, depth = % of egg)

struct AirCellShape: Shape {
    var percent: Double   // 0…40
    func path(in rect: CGRect) -> Path {
        let frac = min(0.45, max(0.04, percent / 100))
        let depth = rect.height * CGFloat(frac)
        var p = Path()
        p.move(to: CGPoint(x: rect.minX + rect.width * 0.08, y: rect.minY + depth * 0.4))
        p.addQuadCurve(
            to: CGPoint(x: rect.maxX - rect.width * 0.08, y: rect.minY + depth * 0.4),
            control: CGPoint(x: rect.midX, y: rect.minY + depth * 1.25))
        return p
    }
}

// MARK: - Blood-vessel network

struct VesselNetwork: Shape {
    func path(in rect: CGRect) -> Path {
        let origin = CGPoint(x: rect.midX, y: rect.midY + rect.height * 0.06)
        var p = Path()
        // Fixed branch angles for a stable "spider" look.
        let angles: [Double] = [20, 65, 110, 155, 200, 245, 290, 335]
        let len = Double(rect.height) * 0.34
        let ox = Double(origin.x), oy = Double(origin.y)
        for a in angles {
            let rad = a * Double.pi / 180
            let end = CGPoint(x: CGFloat(ox + cos(rad) * len),
                              y: CGFloat(oy + sin(rad) * len))
            let ctrl = CGPoint(x: CGFloat(ox + cos(rad + 0.5) * len * 0.6),
                               y: CGFloat(oy + sin(rad + 0.5) * len * 0.6))
            p.move(to: origin)
            p.addQuadCurve(to: end, control: ctrl)
            // Two small forks near the tip.
            let mid = CGPoint(x: (origin.x + end.x) / 2, y: (origin.y + end.y) / 2)
            let mx = Double(mid.x), my = Double(mid.y)
            for d in [-0.5, 0.5] {
                let fr = (a + d * 28) * Double.pi / 180
                let fEnd = CGPoint(x: CGFloat(mx + cos(fr) * len * 0.45),
                                   y: CGFloat(my + sin(fr) * len * 0.45))
                p.move(to: mid)
                p.addQuadCurve(to: fEnd,
                               control: CGPoint(x: (mid.x + fEnd.x) / 2 + 4, y: (mid.y + fEnd.y) / 2))
            }
        }
        return p
    }
}

// MARK: - Egg diagram

struct EggDiagramView: View {
    @Environment(\.palette) private var p

    var showVessels: Bool = true
    var showEmbryo: Bool = true
    var airCellPercent: Double = 12
    var glow: Double = 1.0          // 0…1 intensity of the lamp glow
    var vesselProgress: CGFloat = 1 // 0…1 used to "draw on" the veins

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            let eggW = min(w, h * 0.72)
            let eggH = eggW * 1.38
            ZStack {
                // Lamp glow behind the egg
                Circle()
                    .fill(p.lampGlow)
                    .frame(width: eggW * 2.0, height: eggW * 2.0)
                    .opacity(glow)

                // Egg body — warm translucent amber
                EggShape()
                    .fill(
                        LinearGradient(colors: [p.goldHi.opacity(0.92), p.orange.opacity(0.82)],
                                       startPoint: .top, endPoint: .bottom)
                    )
                    .frame(width: eggW, height: eggH)
                    .glow(p.gold, radius: 26, opacity: 0.5 * glow)

                // Inner shading for depth
                EggShape()
                    .fill(
                        RadialGradient(colors: [Color.clear, p.bgDeep.opacity(0.28)],
                                       center: .center, startRadius: eggW * 0.1, endRadius: eggW * 0.7)
                    )
                    .frame(width: eggW, height: eggH)

                // Vessel network
                if showVessels {
                    VesselNetwork()
                        .trim(from: 0, to: vesselProgress)
                        .stroke(p.red.opacity(0.55), style: StrokeStyle(lineWidth: 1.6, lineCap: .round))
                        .frame(width: eggW, height: eggH)
                        .clipShape(EggShape())
                        .frame(width: eggW, height: eggH)
                }

                // Embryo silhouette (dark mass)
                if showEmbryo {
                    Ellipse()
                        .fill(p.bgDeep.opacity(0.7))
                        .frame(width: eggW * 0.26, height: eggW * 0.30)
                        .offset(y: eggH * 0.07)
                        .blur(radius: 1.5)
                }

                // Air-cell contour at the blunt top
                AirCellShape(percent: airCellPercent)
                    .stroke(p.textPrimary.opacity(0.7), style: StrokeStyle(lineWidth: 1.4, dash: [4, 3]))
                    .frame(width: eggW, height: eggH)
                    .clipShape(EggShape())
                    .frame(width: eggW, height: eggH)

                // Shell outline
                EggShape()
                    .stroke(p.goldHi.opacity(0.9), lineWidth: 1.5)
                    .frame(width: eggW, height: eggH)
            }
            .frame(width: w, height: h)
        }
    }
}
