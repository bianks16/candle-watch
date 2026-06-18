//
//  IncubatorConditionsView.swift
//  CandleWatch
//
//  Screen 11 — manual temperature & humidity log by day, tied to the batch.
//  Honours the temperature unit from Settings.
//

import SwiftUI

struct IncubatorConditionsView: View {
    @EnvironmentObject private var data: AppData
    @EnvironmentObject private var settings: AppSettings
    @Environment(\.palette) private var p

    let batchId: UUID
    @State private var tempInput = ""
    @State private var humidityInput = ""
    @State private var note = ""

    private var batch: Batch? { data.batch(batchId) }
    private var logs: [ConditionLog] { data.conditions(for: batchId) }
    private var unit: TempUnit { settings.tempUnit }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                Card {
                    HStack(spacing: 14) {
                        Image(systemName: "thermometer.medium").font(.system(size: 22)).foregroundColor(p.gold)
                        Text("Steady ~37.5°C and the right humidity drive correct air-cell growth and a strong hatch. Log readings to spot drift.")
                            .font(AppFont.body(12)).foregroundColor(p.textSecondary)
                    }
                }

                addCard

                if logs.isEmpty {
                    EmptyHint(icon: "thermometer.medium",
                              title: "No readings yet",
                              message: "Add temperature and humidity readings to track conditions across incubation.")
                } else {
                    SectionHeader(title: "READINGS")
                    ForEach(logs) { log in row(log) }
                }
            }
            .padding(16)
        }
        .background(ScreenBackground())
        .navigationTitle("Conditions")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var addCard: some View {
        let st = batch.map { IncubationEngine.status(for: $0) }
        return Card {
            VStack(alignment: .leading, spacing: 12) {
                Text("Add reading \(st.map { "· day \(max(0,$0.currentDay))" } ?? "")")
                    .font(AppFont.headline(15)).foregroundColor(p.textPrimary)
                HStack(spacing: 12) {
                    LabeledField(label: "Temp (\(unit.symbol))", placeholder: unit == .celsius ? "37.5" : "99.5",
                                 text: $tempInput, keyboard: .decimalPad)
                    LabeledField(label: "Humidity (%)", placeholder: "55", text: $humidityInput, keyboard: .numberPad)
                }
                LabeledField(label: "Note", placeholder: "e.g. topped up water", text: $note)
                PrimaryButton(title: "Save reading", icon: "plus", enabled: isValid) { save() }
            }
        }
    }

    private var isValid: Bool {
        Double(tempInput.replacingOccurrences(of: ",", with: ".")) != nil &&
        Double(humidityInput.replacingOccurrences(of: ",", with: ".")) != nil
    }

    private func row(_ log: ConditionLog) -> some View {
        Card {
            HStack(spacing: 14) {
                VStack(spacing: 2) {
                    Text("Day").font(AppFont.body(10)).foregroundColor(p.textMuted)
                    Text("\(log.day)").font(AppFont.title(18)).foregroundColor(p.gold)
                }.frame(width: 42)
                Divider().background(p.divider).frame(height: 36)
                HStack(spacing: 18) {
                    metric("\(unit.fromCelsius(log.temperature).oneDecimal)\(unit.symbol)", "temp", p.orange)
                    metric("\(Int(log.humidity))%", "humidity", p.gold)
                }
                Spacer()
                Button(action: { Haptics.tap(); data.deleteCondition(log) }) {
                    Image(systemName: "trash").foregroundColor(p.red)
                }.buttonStyle(PlainButtonStyle())
            }
        }
    }

    private func metric(_ value: String, _ label: String, _ c: Color) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(value).font(AppFont.headline(16)).foregroundColor(c)
            Text(label).font(AppFont.body(11)).foregroundColor(p.textSecondary)
        }
    }

    private func save() {
        guard let t = Double(tempInput.replacingOccurrences(of: ",", with: ".")),
              let h = Double(humidityInput.replacingOccurrences(of: ",", with: ".")) else { return }
        let st = batch.map { IncubationEngine.status(for: $0) }
        let log = ConditionLog(batchId: batchId, date: Date(),
                               day: max(0, st?.currentDay ?? 0),
                               temperature: unit.toCelsius(t),
                               humidity: h, note: note)
        data.addCondition(log)
        tempInput = ""; humidityInput = ""; note = ""
        Haptics.success()
    }
}
