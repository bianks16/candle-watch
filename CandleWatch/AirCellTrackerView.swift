//
//  AirCellTrackerView.swift
//  CandleWatch
//
//  Screen 05 — track the air cell from candling photos. Plots actual size vs
//  the expected curve, assesses humidity (too small = humid, too large = dry),
//  and lets you log a measurement with a photo. iOS 14 safe custom chart.
//

import SwiftUI

struct AirCellTrackerView: View {
    @EnvironmentObject private var data: AppData
    @Environment(\.palette) private var p

    let batchId: UUID
    @State private var showAdd = false

    private var batch: Batch? { data.batch(batchId) }
    private var measures: [AirCellMeasurement] { data.airCells(for: batchId) }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                if let batch = batch {
                    diagramCard(batch)
                    assessmentCard(batch)
                    chartCard(batch)
                    historyCard
                    PrimaryButton(title: "Log air-cell size", icon: "plus") { showAdd = true }
                } else {
                    EmptyHint(icon: "exclamationmark.triangle", title: "Batch not found", message: "")
                }
            }
            .padding(16)
        }
        .background(ScreenBackground())
        .navigationTitle("Air Cell Tracker")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showAdd) {
            if let batch = batch {
                AddAirCellView(batchId: batchId, species: batch.species,
                               defaultDay: IncubationEngine.status(for: batch).currentDay)
                    .environmentObject(data)
                    .paletteFor(p.isDark ? .dark : .light)
            }
        }
    }

    private func diagramCard(_ batch: Batch) -> some View {
        let latest = measures.last
        let pct = latest?.sizePercent ?? AirCellEngine.expectedPercent(day: max(1, IncubationEngine.status(for: batch).currentDay), species: batch.species)
        return Card(padding: 18) {
            VStack(spacing: 10) {
                EggDiagramView(showVessels: false, showEmbryo: true, airCellPercent: pct, glow: 0.9)
                    .frame(width: 140, height: 190)
                Text("Air cell ≈ \(Int(pct))% of egg").font(AppFont.headline(15)).foregroundColor(p.warn)
            }
            .frame(maxWidth: .infinity)
        }
    }

    private func assessmentCard(_ batch: Batch) -> some View {
        Group {
            if let latest = measures.last {
                let a = AirCellEngine.assess(day: latest.day, actualPercent: latest.sizePercent, species: batch.species)
                Card {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            StatusPill(text: a.state.label, color: color(for: a.state),
                                       icon: icon(for: a.state))
                            Spacer()
                            Text("Day \(latest.day)").font(AppFont.body(12)).foregroundColor(p.textMuted)
                        }
                        HStack(spacing: 16) {
                            metric("Actual", "\(Int(a.actualPercent))%", color(for: a.state))
                            metric("Target", "\(Int(a.expectedPercent))%", p.textSecondary)
                        }
                        Text(a.state.advice).font(AppFont.body(13)).foregroundColor(p.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            } else {
                Card {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("No measurements yet").font(AppFont.headline(15)).foregroundColor(p.textPrimary)
                        Text("Candle the blunt end, estimate the air-cell size as a % of the egg, and log it. The app compares it to the ideal curve.")
                            .font(AppFont.body(13)).foregroundColor(p.textSecondary)
                    }
                }
            }
        }
    }

    private func metric(_ label: String, _ value: String, _ c: Color) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(value).font(AppFont.title(20)).foregroundColor(c)
            Text(label).font(AppFont.body(11)).foregroundColor(p.textSecondary)
        }
    }

    private func chartCard(_ batch: Batch) -> some View {
        Card {
            VStack(alignment: .leading, spacing: 10) {
                SectionHeader(title: "GROWTH VS IDEAL", subtitle: "Gold line = ideal · dots = your readings")
                AirCellChart(measures: measures, species: batch.species, palette: p)
                    .frame(height: 170)
            }
        }
    }

    private var historyCard: some View {
        Group {
            if !measures.isEmpty {
                Card {
                    VStack(alignment: .leading, spacing: 0) {
                        ForEach(measures) { m in
                            HStack {
                                Text("Day \(m.day)").font(AppFont.headline(14)).foregroundColor(p.textPrimary).frame(width: 64, alignment: .leading)
                                Text("\(Int(m.sizePercent))%").font(AppFont.mono(15)).foregroundColor(p.warn)
                                Spacer()
                                Text(m.date.shortString).font(AppFont.body(12)).foregroundColor(p.textMuted)
                                Button(action: { Haptics.tap(); data.deleteAirCell(m) }) {
                                    Image(systemName: "trash").font(.system(size: 13)).foregroundColor(p.red)
                                }.buttonStyle(PlainButtonStyle()).padding(.leading, 8)
                            }
                            .padding(.vertical, 8)
                            if m.id != measures.last?.id { Divider().background(p.divider) }
                        }
                    }
                }
            }
        }
    }

    private func color(for s: AirCellState) -> Color {
        switch s {
        case .tooSmall: return p.warn
        case .onTrack:  return p.green
        case .tooLarge: return p.red
        }
    }
    private func icon(for s: AirCellState) -> String {
        switch s {
        case .tooSmall: return "drop.fill"
        case .onTrack:  return "checkmark.circle.fill"
        case .tooLarge: return "flame.fill"
        }
    }
}

// MARK: - Air cell chart

struct AirCellChart: View {
    let measures: [AirCellMeasurement]
    let species: Species
    let palette: Palette

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            let maxDay = max(species.incubationDays, 1)
            let maxPct: CGFloat = 38

            ZStack {
                // Grid lines
                ForEach(0..<4) { i in
                    let y = h * CGFloat(i) / 3
                    Path { p in p.move(to: CGPoint(x: 0, y: y)); p.addLine(to: CGPoint(x: w, y: y)) }
                        .stroke(palette.divider, lineWidth: 1)
                }

                // Expected curve
                Path { path in
                    for day in 1...maxDay {
                        let x = w * CGFloat(day) / CGFloat(maxDay)
                        let pct = CGFloat(AirCellEngine.expectedPercent(day: day, species: species))
                        let y = h - h * pct / maxPct
                        if day == 1 { path.move(to: CGPoint(x: x, y: y)) }
                        else { path.addLine(to: CGPoint(x: x, y: y)) }
                    }
                }
                .stroke(palette.gold, style: StrokeStyle(lineWidth: 2, lineCap: .round))

                // Actual points + connecting line
                if !measures.isEmpty {
                    Path { path in
                        for (i, m) in measures.enumerated() {
                            let x = w * CGFloat(m.day) / CGFloat(maxDay)
                            let y = h - h * CGFloat(m.sizePercent) / maxPct
                            if i == 0 { path.move(to: CGPoint(x: x, y: y)) }
                            else { path.addLine(to: CGPoint(x: x, y: y)) }
                        }
                    }
                    .stroke(palette.warn.opacity(0.7), style: StrokeStyle(lineWidth: 1.5, dash: [3, 3]))

                    ForEach(measures) { m in
                        let x = w * CGFloat(m.day) / CGFloat(maxDay)
                        let y = h - h * CGFloat(m.sizePercent) / maxPct
                        Circle().fill(palette.warn)
                            .frame(width: 9, height: 9)
                            .position(x: x, y: y)
                    }
                }
            }
        }
    }
}

// MARK: - Add measurement

struct AddAirCellView: View {
    @EnvironmentObject private var data: AppData
    @Environment(\.palette) private var p
    @Environment(\.presentationMode) private var presentation

    let batchId: UUID
    let species: Species
    let defaultDay: Int

    @State private var day: Int = 7
    @State private var sizePercent: Double = 12
    @State private var note = ""
    @State private var captured: UIImage? = nil
    @State private var didInit = false

    private var assessment: AirCellAssessment {
        AirCellEngine.assess(day: day, actualPercent: sizePercent, species: species)
    }

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 16) {
                    EggDiagramView(showVessels: false, showEmbryo: true, airCellPercent: sizePercent, glow: 0.9)
                        .frame(width: 130, height: 175)

                    Card {
                        VStack(alignment: .leading, spacing: 14) {
                            StepperRow(label: "Day", value: $day, range: 1...max(1, species.incubationDays))
                            Divider().background(p.divider)
                            HStack {
                                Text("Air-cell size").font(AppFont.body(15)).foregroundColor(p.textPrimary)
                                Spacer()
                                Text("\(Int(sizePercent))%").font(AppFont.mono(16)).foregroundColor(p.warn)
                            }
                            Slider(value: $sizePercent, in: 2...40, step: 1).accentColor(p.warn)
                            HStack {
                                StatusPill(text: assessment.state.label, color: stateColor)
                                Spacer()
                                Text("Target \(Int(assessment.expectedPercent))%").font(AppFont.body(12)).foregroundColor(p.textSecondary)
                            }
                            Text(assessment.state.advice).font(AppFont.body(12)).foregroundColor(p.textSecondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }

                    Card {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("Photo (optional)").font(AppFont.headline(13)).foregroundColor(p.textSecondary)
                            if let img = captured {
                                Image(uiImage: img).resizable().scaledToFill()
                                    .frame(height: 140).frame(maxWidth: .infinity)
                                    .clipShape(RoundedRectangle(cornerRadius: 12))
                            }
                            PhotoCaptureButton(label: captured == nil ? "Attach photo" : "Replace photo") { captured = $0 }
                        }
                    }

                    Card {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Note").font(AppFont.headline(13)).foregroundColor(p.textSecondary)
                            ThemedTextEditor(text: $note, minHeight: 50)
                        }
                    }

                    PrimaryButton(title: "Save measurement", icon: "checkmark.circle.fill") { save() }
                }
                .padding(16)
            }
            .background(ScreenBackground())
            .navigationTitle("Air Cell")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") { presentation.wrappedValue.dismiss() }.foregroundColor(p.textSecondary)
                }
            }
            .onAppear {
                if !didInit {
                    didInit = true
                    day = max(1, min(defaultDay, species.incubationDays))
                    sizePercent = AirCellEngine.expectedPercent(day: day, species: species)
                }
            }
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }

    private var stateColor: Color {
        switch assessment.state {
        case .tooSmall: return p.warn
        case .onTrack:  return p.green
        case .tooLarge: return p.red
        }
    }

    private func save() {
        var file: String? = nil
        if let img = captured { file = Persistence.savePhoto(img) }
        let m = AirCellMeasurement(batchId: batchId, day: day, date: Date(),
                                   sizePercent: sizePercent, photoFile: file, note: note)
        data.addAirCell(m)
        if let f = file {
            data.addPhoto(MarkerPhoto(batchId: batchId, day: day, date: Date(), file: f, caption: "Air cell day \(day)"))
        }
        Haptics.success()
        presentation.wrappedValue.dismiss()
    }
}
