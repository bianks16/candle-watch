//
//  WhatToLookForView.swift
//  CandleWatch
//
//  Screen 04 — the candling guide. Pick a species and a day; see exactly what
//  to look for, how to tell developing vs clear vs quitter, with a live egg
//  diagram for the stage. Includes the air-cell explainer.
//

import SwiftUI

struct WhatToLookForView: View {
    @EnvironmentObject private var settings: AppSettings
    @Environment(\.palette) private var p

    @State private var species: Species = .chicken
    @State private var day: Int = 7
    @State private var didLoad = false

    private var stage: CandlingStage { CandlingGuide.stage(forDay: day, species: species) }
    private var guidance: CandlingGuidance {
        CandlingGuide.guidance(forDay: day, species: species, eggColor: settings.defaultEggColor)
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                speciesPicker
                diagram
                daySlider
                guidanceCard
                meaningsCard
                airCellExplainer
            }
            .padding(16)
        }
        .background(ScreenBackground())
        .navigationTitle("What to Look For")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            if !didLoad {
                didLoad = true
                species = settings.defaultSpecies
                day = species.defaultCandlingDays.first ?? 7
            }
        }
    }

    private var speciesPicker: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(Species.allCases) { s in
                    Button(action: {
                        Haptics.tap(); species = s
                        if day > s.incubationDays - 1 { day = s.defaultCandlingDays.first ?? 7 }
                    }) {
                        HStack(spacing: 5) {
                            Text(s.emoji)
                            Text(s.label).font(AppFont.headline(13))
                        }
                        .foregroundColor(s == species ? p.onGold : p.textPrimary)
                        .padding(.horizontal, 12).padding(.vertical, 9)
                        .background(Capsule().fill(s == species ? p.gold : p.card))
                        .overlay(Capsule().stroke(s == species ? Color.clear : p.border, lineWidth: 1))
                    }.buttonStyle(PlainButtonStyle())
                }
            }
        }
    }

    private var diagram: some View {
        Card(padding: 18) {
            VStack(spacing: 12) {
                EggDiagramView(showVessels: true,
                               showEmbryo: stage != .early,
                               airCellPercent: stage == .late ? 26 : (stage == .mid ? 14 : 8),
                               glow: 1.0,
                               vesselProgress: stage == .early ? 0.6 : 1.0)
                    .frame(width: 150, height: 200)
                Text("Day \(day) · \(species.label)").font(AppFont.headline(15)).foregroundColor(p.gold)
                Text(guidance.stageTitle).font(AppFont.body(13)).foregroundColor(p.textSecondary)
            }
            .frame(maxWidth: .infinity)
        }
    }

    private var daySlider: some View {
        Card {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text("Day").font(AppFont.headline(14)).foregroundColor(p.textSecondary)
                    Spacer()
                    Text("\(day) of \(species.incubationDays)").font(AppFont.mono(15)).foregroundColor(p.gold)
                }
                Slider(value: Binding(get: { Double(day) },
                                      set: { day = Int($0.rounded()) }),
                       in: 1...Double(species.incubationDays - 1), step: 1)
                    .accentColor(p.gold)
                HStack(spacing: 8) {
                    ForEach(species.defaultCandlingDays, id: \.self) { d in
                        ChipButton(title: "Day \(d)") { day = d }
                    }
                }
            }
        }
    }

    private var guidanceCard: some View {
        Card {
            VStack(alignment: .leading, spacing: 10) {
                Label("Look for", systemImage: "magnifyingglass")
                    .font(AppFont.headline(15)).foregroundColor(p.gold)
                ForEach(guidance.lookFor, id: \.self) { item in
                    HStack(alignment: .top, spacing: 8) {
                        Circle().fill(p.gold).frame(width: 5, height: 5).padding(.top, 6)
                        Text(item).font(AppFont.body(14)).foregroundColor(p.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
        }
    }

    private var meaningsCard: some View {
        Card {
            VStack(alignment: .leading, spacing: 12) {
                meaning(color: p.green, icon: "heart.fill", title: "Developing", text: guidance.developing)
                Divider().background(p.divider)
                meaning(color: p.red, icon: "circle.dashed", title: "Clear (infertile)", text: guidance.clear)
                Divider().background(p.divider)
                meaning(color: p.red, icon: "xmark.octagon.fill", title: "Quitter (died)", text: guidance.quitter)
            }
        }
    }

    private func meaning(color: Color, icon: String, title: String, text: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon).font(.system(size: 16)).foregroundColor(color).frame(width: 24)
            VStack(alignment: .leading, spacing: 3) {
                Text(title).font(AppFont.headline(14)).foregroundColor(p.textPrimary)
                Text(text).font(AppFont.body(13)).foregroundColor(p.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private var airCellExplainer: some View {
        Card {
            VStack(alignment: .leading, spacing: 8) {
                Label("Air cell", systemImage: "drop.fill").font(AppFont.headline(15)).foregroundColor(p.warn)
                Text("The air cell at the blunt end grows as the egg loses moisture. By hatch it should be roughly a third of the egg. Too small means it's too humid; too large means too dry. Track it on the Air Cell screen.")
                    .font(AppFont.body(13)).foregroundColor(p.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}
