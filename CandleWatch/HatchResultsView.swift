//
//  HatchResultsView.swift
//  CandleWatch
//
//  Screen 10 — batch results: set, fertility %, hatch % of set / of fertile,
//  clears, quitters, dead-in-shell, plus tailored "what to improve" tips.
//

import SwiftUI

struct HatchResultsView: View {
    @EnvironmentObject private var data: AppData
    @Environment(\.palette) private var p

    let batchId: UUID
    private var batch: Batch? { data.batch(batchId) }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                if let batch = batch {
                    let r = HatchResultsEngine.compute(batch: batch, hatchedCount: data.hatchedCount(for: batchId))
                    percentCard(r)
                    breakdownCard(r)
                    outcomeChart(r)
                    suggestionsCard(r)
                } else {
                    EmptyHint(icon: "exclamationmark.triangle", title: "Batch not found", message: "")
                }
            }
            .padding(16)
        }
        .background(ScreenBackground())
        .navigationTitle("Hatch Results")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func percentCard(_ r: HatchResults) -> some View {
        Card(padding: 18) {
            VStack(spacing: 16) {
                HStack(spacing: 12) {
                    bigPct("Fertility", r.fertilityPercent, p.gold)
                    bigPct("Hatch / set", r.hatchOfSetPercent, p.green)
                    bigPct("Hatch / fertile", r.hatchOfFertilePercent, p.orange)
                }
            }
        }
    }

    private func bigPct(_ label: String, _ value: Double, _ color: Color) -> some View {
        VStack(spacing: 6) {
            Text(value.pct0).font(AppFont.display(26)).foregroundColor(color)
            Text(label).font(AppFont.body(11)).foregroundColor(p.textSecondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
    }

    private func breakdownCard(_ r: HatchResults) -> some View {
        Card {
            VStack(spacing: 0) {
                statRow("Eggs set", "\(r.eggsSet)", p.textPrimary)
                divider
                statRow("Fertile", "\(r.fertile)", p.gold)
                divider
                statRow("Hatched", "\(r.hatched)", p.green)
                divider
                statRow("Clear (infertile)", "\(r.clear)", p.red)
                divider
                statRow("Quitters (early death)", "\(r.quitters)", p.red)
                divider
                statRow("Dead in shell", "\(r.deadInShell)", p.orange)
            }
        }
    }

    private var divider: some View { Divider().background(p.divider) }

    private func statRow(_ label: String, _ value: String, _ color: Color) -> some View {
        HStack {
            Text(label).font(AppFont.body(15)).foregroundColor(p.textSecondary)
            Spacer()
            Text(value).font(AppFont.headline(16)).foregroundColor(color)
        }
        .padding(.vertical, 11)
    }

    private func outcomeChart(_ r: HatchResults) -> some View {
        let items: [(String, Int, Color)] = [
            ("Hatched", r.hatched, p.green),
            ("Dead-in-shell", r.deadInShell, p.orange),
            ("Quitter", r.quitters, p.red),
            ("Clear", r.clear, p.textMuted)
        ]
        let total = max(1, r.eggsSet)
        return Card {
            VStack(alignment: .leading, spacing: 12) {
                SectionHeader(title: "OUTCOME OF \(r.eggsSet) EGGS")
                ForEach(items.indices, id: \.self) { i in
                    let it = items[i]
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text(it.0).font(AppFont.body(13)).foregroundColor(p.textSecondary)
                            Spacer()
                            Text("\(it.1)").font(AppFont.headline(13)).foregroundColor(it.2)
                        }
                        ProgressBar(fraction: Double(it.1) / Double(total), color: it.2)
                            .frame(height: 8)
                    }
                }
            }
        }
    }

    private func suggestionsCard(_ r: HatchResults) -> some View {
        Card {
            VStack(alignment: .leading, spacing: 10) {
                Label("What to improve", systemImage: "lightbulb.fill")
                    .font(AppFont.headline(15)).foregroundColor(p.gold)
                ForEach(r.suggestions, id: \.self) { s in
                    HStack(alignment: .top, spacing: 8) {
                        Circle().fill(p.gold).frame(width: 5, height: 5).padding(.top, 6)
                        Text(s).font(AppFont.body(13)).foregroundColor(p.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
        }
    }
}
