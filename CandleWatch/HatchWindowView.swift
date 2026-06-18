//
//  HatchWindowView.swift
//  CandleWatch
//
//  Screen 09 — pip & hatch. Log chicks as they hatch by day, mark assisted
//  hatches, and watch progress against the fertile count.
//

import SwiftUI

struct HatchWindowView: View {
    @EnvironmentObject private var data: AppData
    @Environment(\.palette) private var p

    let batchId: UUID
    @State private var count = 1
    @State private var assisted = false
    @State private var note = ""

    private var batch: Batch? { data.batch(batchId) }
    private var events: [HatchEvent] { data.hatchEvents(for: batchId) }
    private var totalHatched: Int { data.hatchedCount(for: batchId) }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                if let batch = batch {
                    progressCard(batch)
                    Card {
                        HStack(spacing: 14) {
                            Image(systemName: "exclamationmark.bubble.fill").foregroundColor(p.gold)
                            Text("Only assist if a chick is stuck after a long time — premature help causes bleeding. Let nature work first.")
                                .font(AppFont.body(12)).foregroundColor(p.textSecondary)
                        }
                    }
                    addCard(batch)
                    if !events.isEmpty {
                        SectionHeader(title: "HATCH LOG")
                        ForEach(events) { e in row(e) }
                    }
                } else {
                    EmptyHint(icon: "exclamationmark.triangle", title: "Batch not found", message: "")
                }
            }
            .padding(16)
        }
        .background(ScreenBackground())
        .navigationTitle("Hatch Window")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func progressCard(_ batch: Batch) -> some View {
        let fertile = max(0, batch.eggCount - batch.eggs.filter { $0.classification == .clear }.count)
        let frac = fertile > 0 ? Double(totalHatched) / Double(fertile) : 0
        return Card(padding: 18) {
            VStack(spacing: 12) {
                Text("🐣").font(.system(size: 40))
                Text("\(totalHatched) hatched").font(AppFont.display(28)).foregroundColor(p.textPrimary)
                Text("of \(fertile) fertile eggs").font(AppFont.body(13)).foregroundColor(p.textSecondary)
                ProgressBar(fraction: frac, color: p.green)
                    .frame(height: 10)
            }
            .frame(maxWidth: .infinity)
        }
    }

    private func addCard(_ batch: Batch) -> some View {
        let st = IncubationEngine.status(for: batch)
        return Card {
            VStack(alignment: .leading, spacing: 14) {
                Text("Log hatched chicks").font(AppFont.headline(15)).foregroundColor(p.textPrimary)
                StepperRow(label: "Chicks this entry", value: $count, range: 1...100)
                Toggle(isOn: $assisted) {
                    Text("Assisted hatch").font(AppFont.body(15)).foregroundColor(p.textPrimary)
                }.toggleStyle(SwitchToggleStyle(tint: p.gold))
                LabeledField(label: "Note", placeholder: "e.g. first pip in the morning", text: $note)
                PrimaryButton(title: "Add to hatch log", icon: "plus") {
                    let e = HatchEvent(batchId: batchId, date: Date(),
                                       day: max(0, st.currentDay), count: count,
                                       assisted: assisted, note: note)
                    data.addHatchEvent(e)
                    note = ""; assisted = false; count = 1
                    Haptics.success()
                }
            }
        }
    }

    private func row(_ e: HatchEvent) -> some View {
        Card {
            HStack(spacing: 12) {
                Text("🐥").font(.system(size: 22))
                VStack(alignment: .leading, spacing: 2) {
                    Text("\(e.count) hatched\(e.assisted ? " · assisted" : "")")
                        .font(AppFont.headline(14)).foregroundColor(p.textPrimary)
                    Text("Day \(e.day) · \(e.date.shortString)").font(AppFont.body(12)).foregroundColor(p.textMuted)
                    if !e.note.isEmpty { Text(e.note).font(AppFont.body(12)).foregroundColor(p.textSecondary) }
                }
                Spacer()
                Button(action: { Haptics.tap(); data.deleteHatchEvent(e) }) {
                    Image(systemName: "trash").foregroundColor(p.red)
                }.buttonStyle(PlainButtonStyle())
            }
        }
    }
}

// MARK: - Progress bar

struct ProgressBar: View {
    let fraction: Double
    let color: Color
    @Environment(\.palette) private var p

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(p.bgSoft)
                Capsule().fill(color)
                    .frame(width: max(0, min(1, fraction)) * geo.size.width)
            }
        }
    }
}
