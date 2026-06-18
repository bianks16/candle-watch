//
//  PostHatchHandoffView.swift
//  CandleWatch
//
//  Screen 14 — hand the chicks off to the brooder: date, chick count, brooder
//  temperature, and first-care notes (warmth / water).
//

import SwiftUI

struct PostHatchHandoffView: View {
    @EnvironmentObject private var data: AppData
    @EnvironmentObject private var settings: AppSettings
    @Environment(\.palette) private var p

    let batchId: UUID
    @State private var chickCount = 0
    @State private var brooderTempInput = ""
    @State private var notes = ""
    @State private var didInit = false

    private var handoffs: [BrooderHandoff] { data.handoffs(for: batchId) }
    private var unit: TempUnit { settings.tempUnit }

    private let careTips = [
        ("Warmth", "Start the brooder at ~35°C under the lamp, dropping ~3°C a week. Chicks pant if too hot, huddle if too cold."),
        ("Water", "Shallow water with clean pebbles to prevent drowning. Dip a few beaks to show them where it is."),
        ("Feed", "Offer chick crumb once they're active. They live off the yolk for the first day."),
        ("Dry first", "Leave chicks in the incubator until fluffed and steady before moving them.")
    ]

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                addCard
                if !careTips.isEmpty { careCard }
                if !handoffs.isEmpty {
                    SectionHeader(title: "HANDOFFS")
                    ForEach(handoffs) { h in row(h) }
                }
            }
            .padding(16)
        }
        .background(ScreenBackground())
        .navigationTitle("Brooder Handoff")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            if !didInit {
                didInit = true
                chickCount = data.hatchedCount(for: batchId)
                brooderTempInput = unit == .celsius ? "35" : "95"
            }
        }
    }

    private var addCard: some View {
        Card {
            VStack(alignment: .leading, spacing: 14) {
                Text("Move chicks to the brooder").font(AppFont.headline(15)).foregroundColor(p.textPrimary)
                StepperRow(label: "Chicks moved", value: $chickCount, range: 0...500)
                LabeledField(label: "Brooder temp (\(unit.symbol))",
                             placeholder: unit == .celsius ? "35" : "95",
                             text: $brooderTempInput, keyboard: .decimalPad)
                LabeledField(label: "Care notes", placeholder: "e.g. dipped beaks, lamp on", text: $notes)
                PrimaryButton(title: "Log handoff", icon: "arrow.right.circle.fill", enabled: chickCount > 0) { save() }
            }
        }
    }

    private var careCard: some View {
        Card {
            VStack(alignment: .leading, spacing: 12) {
                Label("First-day care", systemImage: "heart.text.square.fill")
                    .font(AppFont.headline(15)).foregroundColor(p.gold)
                ForEach(careTips.indices, id: \.self) { i in
                    VStack(alignment: .leading, spacing: 2) {
                        Text(careTips[i].0).font(AppFont.headline(13)).foregroundColor(p.orange)
                        Text(careTips[i].1).font(AppFont.body(12)).foregroundColor(p.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    if i != careTips.count - 1 { Divider().background(p.divider) }
                }
            }
        }
    }

    private func row(_ h: BrooderHandoff) -> some View {
        Card {
            HStack(spacing: 12) {
                Text("🐥").font(.system(size: 22))
                VStack(alignment: .leading, spacing: 2) {
                    Text("\(h.chickCount) chicks → brooder").font(AppFont.headline(14)).foregroundColor(p.textPrimary)
                    Text("\(h.date.mediumString) · \(unit.fromCelsius(h.brooderTemp).oneDecimal)\(unit.symbol)")
                        .font(AppFont.body(12)).foregroundColor(p.textMuted)
                    if !h.careNotes.isEmpty { Text(h.careNotes).font(AppFont.body(12)).foregroundColor(p.textSecondary) }
                }
                Spacer()
                Button(action: { Haptics.tap(); data.deleteHandoff(h) }) {
                    Image(systemName: "trash").foregroundColor(p.red)
                }.buttonStyle(PlainButtonStyle())
            }
        }
    }

    private func save() {
        let temp = Double(brooderTempInput.replacingOccurrences(of: ",", with: ".")) ?? (unit == .celsius ? 35 : 95)
        let h = BrooderHandoff(batchId: batchId, date: Date(), chickCount: chickCount,
                               brooderTemp: unit.toCelsius(temp), careNotes: notes)
        data.addHandoff(h)
        notes = ""
        Haptics.success()
    }
}
