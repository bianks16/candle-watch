//
//  CandleSessionView.swift
//  CandleWatch
//
//  Screen 03 — a candling session for a checkpoint day. Per egg: tap to cycle
//  developing → clear → quitter → pending. Live counters, day guidance, an
//  optional through-light photo, and a note. Saving updates egg classifications
//  and records a session snapshot.
//

import SwiftUI

struct CandleSessionView: View {
    @EnvironmentObject private var data: AppData
    @Environment(\.palette) private var p
    @Environment(\.presentationMode) private var presentation

    let batchId: UUID
    let initialDay: Int

    @State private var day: Int = 7
    @State private var results: [UUID: EggClassification] = [:]
    @State private var note = ""
    @State private var showGuide = true
    @State private var captured: UIImage? = nil
    @State private var saved = false
    @State private var didLoad = false

    private var batch: Batch? { data.batch(batchId) }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                if let batch = batch {
                    daySelector(batch)
                    guidanceCard(batch)
                    counters
                    legend
                    eggGrid(batch)
                    photoSection(batch)
                    Card {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Session note").font(AppFont.headline(13)).foregroundColor(p.textSecondary)
                            ThemedTextEditor(text: $note, minHeight: 60)
                        }
                    }
                    PrimaryButton(title: "Save candling", icon: "checkmark.circle.fill") { save(batch) }
                    if saved {
                        Label("Saved · counters updated", systemImage: "checkmark.circle.fill")
                            .font(AppFont.headline(14)).foregroundColor(p.green)
                    }
                } else {
                    EmptyHint(icon: "exclamationmark.triangle", title: "Batch not found", message: "This batch may have been deleted.")
                }
            }
            .padding(16)
        }
        .background(ScreenBackground())
        .navigationTitle("Candle Session")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear(perform: load)
    }

    // MARK: Load

    private func load() {
        guard !didLoad, let batch = batch else { return }
        didLoad = true
        day = initialDay
        var r: [UUID: EggClassification] = [:]
        for egg in batch.eggs { r[egg.id] = egg.classification }
        results = r
        // Pre-fill the note from an existing session on this day, if any.
        if let existing = data.sessions(for: batchId).first(where: { $0.day == day }) {
            note = existing.note
        }
    }

    // MARK: Day selector

    private func daySelector(_ batch: Batch) -> some View {
        let st = IncubationEngine.status(for: batch)
        var days = batch.candlingDays.sorted()
        if st.currentDay > 0 && !days.contains(st.currentDay) { days.append(st.currentDay); days.sort() }
        return Card {
            VStack(alignment: .leading, spacing: 8) {
                Text("Checkpoint day · batch is on \(st.dayLabel.lowercased())")
                    .font(AppFont.body(12)).foregroundColor(p.textSecondary)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(days, id: \.self) { d in
                            Button(action: { Haptics.tap(); day = d; loadNoteForDay() }) {
                                Text("Day \(d)")
                                    .font(AppFont.headline(14))
                                    .foregroundColor(d == day ? p.onGold : p.textPrimary)
                                    .padding(.horizontal, 14).padding(.vertical, 9)
                                    .background(Capsule().fill(d == day ? p.gold : p.bgSoft))
                                    .overlay(Capsule().stroke(d == day ? Color.clear : p.border, lineWidth: 1))
                            }.buttonStyle(PlainButtonStyle())
                        }
                    }
                }
            }
        }
    }

    private func loadNoteForDay() {
        if let existing = data.sessions(for: batchId).first(where: { $0.day == day }) {
            note = existing.note
        } else {
            note = ""
        }
    }

    // MARK: Guidance

    private func guidanceCard(_ batch: Batch) -> some View {
        let g = CandlingGuide.guidance(forDay: day, species: batch.species, eggColor: batch.eggColor)
        return Card {
            VStack(alignment: .leading, spacing: 10) {
                Button(action: { withAnimation { showGuide.toggle() } }) {
                    HStack {
                        Image(systemName: "lightbulb.fill").foregroundColor(p.gold)
                        Text(g.stageTitle).font(AppFont.headline(15)).foregroundColor(p.textPrimary)
                        Spacer()
                        Image(systemName: showGuide ? "chevron.up" : "chevron.down").foregroundColor(p.textMuted)
                    }
                }.buttonStyle(PlainButtonStyle())

                if showGuide {
                    ForEach(g.lookFor, id: \.self) { item in
                        HStack(alignment: .top, spacing: 8) {
                            Circle().fill(p.gold).frame(width: 5, height: 5).padding(.top, 6)
                            Text(item).font(AppFont.body(13)).foregroundColor(p.textSecondary)
                        }
                    }
                    Text(g.difficultyNote)
                        .font(AppFont.body(12)).foregroundColor(p.warn)
                        .padding(.top, 2)
                }
            }
        }
    }

    // MARK: Counters

    private var counters: some View {
        HStack(spacing: 10) {
            StatTile(value: "\(count(.developing))", label: "Developing", color: p.green, icon: "heart.fill")
            StatTile(value: "\(count(.clear))", label: "Clear", color: p.red, icon: "circle.dashed")
            StatTile(value: "\(count(.quitter))", label: "Quitter", color: p.red, icon: "xmark.octagon")
            StatTile(value: "\(count(.pending))", label: "Pending", color: p.gold, icon: "questionmark")
        }
    }

    private var legend: some View {
        HStack(spacing: 14) {
            legendItem(p.green, "Developing")
            legendItem(p.red, "Clear / Quitter")
            legendItem(p.gold, "Pending")
            Spacer()
            Text("Tap to cycle").font(AppFont.body(11)).foregroundColor(p.textMuted)
        }
        .padding(.horizontal, 2)
    }

    private func legendItem(_ c: Color, _ t: String) -> some View {
        HStack(spacing: 5) {
            Circle().fill(c).frame(width: 9, height: 9)
            Text(t).font(AppFont.body(11)).foregroundColor(p.textSecondary)
        }
    }

    // MARK: Egg grid

    private func eggGrid(_ batch: Batch) -> some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 56), spacing: 10)], spacing: 10) {
            ForEach(batch.eggs) { egg in
                EggCell(number: egg.number,
                        classification: results[egg.id] ?? .pending,
                        palette: p) {
                    cycle(egg.id)
                }
            }
        }
    }

    private func cycle(_ eggId: UUID) {
        Haptics.tap()
        let current = results[eggId] ?? .pending
        let order: [EggClassification] = [.developing, .clear, .quitter, .pending]
        let idx = order.firstIndex(of: current) ?? 3
        results[eggId] = order[(idx + 1) % order.count]
    }

    // MARK: Photo

    private func photoSection(_ batch: Batch) -> some View {
        Card {
            VStack(alignment: .leading, spacing: 10) {
                Text("Through-light photo (optional)").font(AppFont.headline(13)).foregroundColor(p.textSecondary)
                if let img = captured {
                    Image(uiImage: img).resizable().scaledToFill()
                        .frame(height: 150).frame(maxWidth: .infinity)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                }
                PhotoCaptureButton(label: captured == nil ? "Attach photo" : "Replace photo") { img in
                    captured = img
                }
            }
        }
    }

    // MARK: Save

    private func count(_ c: EggClassification) -> Int { results.values.filter { $0 == c }.count }

    private func save(_ batch: Batch) {
        data.saveCandleSession(batchId: batchId, day: day, results: results, note: note)
        if let img = captured, let file = Persistence.savePhoto(img) {
            data.addPhoto(MarkerPhoto(batchId: batchId, day: day, date: Date(), file: file,
                                      caption: "Candling day \(day)"))
            captured = nil
        }
        Haptics.success()
        withAnimation { saved = true }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) { withAnimation { saved = false } }
    }
}

// MARK: - Egg cell

struct EggCell: View {
    let number: Int
    let classification: EggClassification
    let palette: Palette
    let action: () -> Void

    private var color: Color { palette.statusColor(classification) }

    var body: some View {
        Button(action: action) {
            VStack(spacing: 3) {
                ZStack {
                    EggShape()
                        .fill(classification == .pending ? palette.bgSoft : color.opacity(0.22))
                        .frame(width: 34, height: 46)
                    EggShape()
                        .stroke(color, lineWidth: 2)
                        .frame(width: 34, height: 46)
                    Image(systemName: classification.icon)
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(color)
                }
                Text("\(number)").font(AppFont.body(11)).foregroundColor(palette.textSecondary)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 6)
            .background(RoundedRectangle(cornerRadius: 12).fill(palette.card))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(palette.border, lineWidth: 1))
        }
        .buttonStyle(PlainButtonStyle())
    }
}
