//
//  TurningLogView.swift
//  CandleWatch
//
//  Screen 07 — egg turning log up to lockdown. Record auto/manual turning and
//  frequency; the screen reminds you to stop turning on the lockdown day.
//

import SwiftUI

struct TurningLogView: View {
    @EnvironmentObject private var data: AppData
    @Environment(\.palette) private var p

    let batchId: UUID
    @State private var auto = true
    @State private var timesPerDay = 4
    @State private var note = ""

    private var batch: Batch? { data.batch(batchId) }
    private var logs: [TurningLog] { data.turnings(for: batchId) }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                if let batch = batch { lockdownBanner(batch) }

                Card {
                    VStack(alignment: .leading, spacing: 14) {
                        Text("Log a turning routine").font(AppFont.headline(15)).foregroundColor(p.textPrimary)
                        Toggle(isOn: $auto) {
                            Text(auto ? "Automatic turner" : "Manual turning")
                                .font(AppFont.body(15)).foregroundColor(p.textPrimary)
                        }.toggleStyle(SwitchToggleStyle(tint: p.gold))
                        Divider().background(p.divider)
                        StepperRow(label: "Times per day", value: $timesPerDay, range: 0...12)
                        LabeledField(label: "Note", placeholder: "e.g. switched to auto turner", text: $note)
                        PrimaryButton(title: "Add entry", icon: "plus") { addEntry() }
                    }
                }

                if logs.isEmpty {
                    EmptyHint(icon: "arrow.triangle.2.circlepath",
                              title: "No turning logged",
                              message: "Record how often you turn the eggs. Stop at lockdown.")
                } else {
                    SectionHeader(title: "TURNING HISTORY")
                    ForEach(logs) { log in row(log) }
                }
            }
            .padding(16)
        }
        .background(ScreenBackground())
        .navigationTitle("Turning Log")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func lockdownBanner(_ batch: Batch) -> some View {
        let st = IncubationEngine.status(for: batch)
        let stop = st.daysToLockdown <= 0
        return Card {
            HStack(spacing: 14) {
                Image(systemName: stop ? "hand.raised.fill" : "clock.fill")
                    .font(.system(size: 22)).foregroundColor(stop ? p.red : p.warn)
                VStack(alignment: .leading, spacing: 3) {
                    Text(stop ? "Stop turning now" : "Turn until lockdown")
                        .font(AppFont.headline(15)).foregroundColor(p.textPrimary)
                    Text(stop ? "You're at or past lockdown (day \(st.lockdownDay)). Turning should be off."
                              : "Lockdown is day \(st.lockdownDay) — in \(st.daysToLockdown) day(s).")
                        .font(AppFont.body(12)).foregroundColor(p.textSecondary)
                }
                Spacer()
            }
        }
    }

    private func row(_ log: TurningLog) -> some View {
        Card {
            HStack(spacing: 12) {
                Image(systemName: log.auto ? "gearshape.2.fill" : "hand.point.up.left.fill")
                    .foregroundColor(p.gold).frame(width: 26)
                VStack(alignment: .leading, spacing: 2) {
                    Text("\(log.auto ? "Auto" : "Manual") · \(log.timesPerDay)×/day")
                        .font(AppFont.headline(14)).foregroundColor(p.textPrimary)
                    Text(log.date.mediumString).font(AppFont.body(12)).foregroundColor(p.textMuted)
                    if !log.note.isEmpty {
                        Text(log.note).font(AppFont.body(12)).foregroundColor(p.textSecondary)
                    }
                }
                Spacer()
                Button(action: { Haptics.tap(); data.deleteTurning(log) }) {
                    Image(systemName: "trash").foregroundColor(p.red)
                }.buttonStyle(PlainButtonStyle())
            }
        }
    }

    private func addEntry() {
        let log = TurningLog(batchId: batchId, date: Date(), auto: auto, timesPerDay: timesPerDay, note: note)
        data.addTurning(log)
        note = ""
        Haptics.success()
    }
}
