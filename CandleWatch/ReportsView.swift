//
//  ReportsView.swift
//  CandleWatch
//
//  Screen 15 — incubation report. Pick a batch (or use the one passed in),
//  preview the summary, and export a PDF via the share sheet.
//

import SwiftUI

struct ReportsView: View {
    @EnvironmentObject private var data: AppData
    @EnvironmentObject private var settings: AppSettings
    @Environment(\.palette) private var p

    var batchId: UUID? = nil

    @State private var selectedId: UUID? = nil
    @State private var shareURL: URL? = nil
    @State private var showShare = false

    private var batch: Batch? { data.batch(selectedId) }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                if data.batches.isEmpty {
                    EmptyHint(icon: "doc.text", title: "No batches", message: "Add a batch to generate an incubation report.")
                } else {
                    if batchId == nil { batchPicker }
                    if let batch = batch {
                        preview(batch)
                        PrimaryButton(title: "Export PDF", icon: "square.and.arrow.up") { export(batch) }
                    } else {
                        Text("Select a batch to preview its report.")
                            .font(AppFont.body(13)).foregroundColor(p.textMuted)
                    }
                }
            }
            .padding(16)
        }
        .background(ScreenBackground())
        .navigationTitle("Reports")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { if selectedId == nil { selectedId = batchId ?? data.batches.first?.id } }
        .sheet(isPresented: $showShare) {
            if let url = shareURL { ShareSheet(items: [url]) }
        }
    }

    private var batchPicker: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(data.batches.sorted { $0.setDate > $1.setDate }) { b in
                    Button(action: { Haptics.tap(); selectedId = b.id }) {
                        Text(b.name)
                            .font(AppFont.headline(14))
                            .foregroundColor(b.id == selectedId ? p.onGold : p.textPrimary)
                            .padding(.horizontal, 14).padding(.vertical, 9)
                            .background(Capsule().fill(b.id == selectedId ? p.gold : p.card))
                            .overlay(Capsule().stroke(b.id == selectedId ? Color.clear : p.border, lineWidth: 1))
                    }.buttonStyle(PlainButtonStyle())
                }
            }
        }
    }

    private func preview(_ batch: Batch) -> some View {
        let st = IncubationEngine.status(for: batch)
        let r = HatchResultsEngine.compute(batch: batch, hatchedCount: data.hatchedCount(for: batch.id))
        return Card {
            VStack(alignment: .leading, spacing: 10) {
                Text(batch.name).font(AppFont.title(18)).foregroundColor(p.textPrimary)
                Text("\(batch.species.emoji) \(batch.species.label) · \(st.dayLabel)")
                    .font(AppFont.body(13)).foregroundColor(p.textSecondary)
                Divider().background(p.divider)
                line("Candling sessions", "\(data.sessions(for: batch.id).count)")
                line("Fertility", r.fertilityPercent.pct0)
                line("Hatch of set", r.hatchOfSetPercent.pct0)
                line("Hatch of fertile", r.hatchOfFertilePercent.pct0)
                line("Air-cell readings", "\(data.airCells(for: batch.id).count)")
                line("Condition logs", "\(data.conditions(for: batch.id).count)")
                Text("Exports a full PDF with sessions, results, air-cell and conditions.")
                    .font(AppFont.body(11)).foregroundColor(p.textMuted)
            }
        }
    }

    private func line(_ label: String, _ value: String) -> some View {
        HStack {
            Text(label).font(AppFont.body(14)).foregroundColor(p.textSecondary)
            Spacer()
            Text(value).font(AppFont.headline(15)).foregroundColor(p.gold)
        }
    }

    private func export(_ batch: Batch) {
        if let url = PDFReport.generate(batch: batch, data: data, settings: settings) {
            shareURL = url
            Haptics.success()
            showShare = true
        }
    }
}
