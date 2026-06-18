//
//  PDFReport.swift
//  CandleWatch
//
//  Builds a printable incubation report PDF for a batch via UIGraphicsPDFRenderer.
//

import UIKit

enum PDFReport {

    static func generate(batch: Batch, data: AppData, settings: AppSettings) -> URL? {
        let pageW: CGFloat = 612, pageH: CGFloat = 792   // US Letter @72dpi
        let margin: CGFloat = 44
        let bounds = CGRect(x: 0, y: 0, width: pageW, height: pageH)
        let renderer = UIGraphicsPDFRenderer(bounds: bounds)

        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("CandleWatch-\(batch.name).pdf")

        let st = IncubationEngine.status(for: batch)
        let results = HatchResultsEngine.compute(batch: batch, hatchedCount: data.hatchedCount(for: batch.id))
        let unit = settings.tempUnit

        do {
            try renderer.writePDF(to: url) { ctx in
                var y: CGFloat = margin
                ctx.beginPage()

                func newPageIfNeeded(_ needed: CGFloat) {
                    if y + needed > pageH - margin {
                        ctx.beginPage(); y = margin
                    }
                }
                func text(_ s: String, size: CGFloat, weight: UIFont.Weight, color: UIColor = .black, indent: CGFloat = 0) {
                    let font = UIFont.systemFont(ofSize: size, weight: weight)
                    let attrs: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: color]
                    let rect = CGRect(x: margin + indent, y: y, width: pageW - margin * 2 - indent, height: 1000)
                    let bounding = (s as NSString).boundingRect(with: CGSize(width: rect.width, height: .greatestFiniteMagnitude),
                                                                options: [.usesLineFragmentOrigin, .usesFontLeading],
                                                                attributes: attrs, context: nil)
                    newPageIfNeeded(bounding.height + 4)
                    (s as NSString).draw(with: CGRect(x: margin + indent, y: y, width: rect.width, height: bounding.height + 4),
                                         options: [.usesLineFragmentOrigin, .usesFontLeading], attributes: attrs, context: nil)
                    y += bounding.height + 6
                }
                func rule() {
                    newPageIfNeeded(12)
                    let path = UIBezierPath()
                    path.move(to: CGPoint(x: margin, y: y)); path.addLine(to: CGPoint(x: pageW - margin, y: y))
                    UIColor(white: 0.8, alpha: 1).setStroke(); path.lineWidth = 0.5; path.stroke()
                    y += 12
                }

                // Header
                text("Candle Watch — Incubation Report", size: 22, weight: .bold)
                text(batch.name, size: 15, weight: .semibold, color: UIColor(white: 0.3, alpha: 1))
                text("Generated \(Date().mediumString)", size: 10, weight: .regular, color: .gray)
                rule()

                // Batch summary
                text("Batch", size: 14, weight: .bold)
                text("Species: \(batch.species.label)  ·  Incubation \(batch.species.incubationDays) days  ·  Lockdown day \(batch.species.lockdownDay)", size: 11, weight: .regular)
                text("Set date: \(batch.setDate.mediumString)  ·  Eggs set: \(batch.eggCount)", size: 11, weight: .regular)
                text("Source: \(batch.source.label)\(batch.sourceName.isEmpty ? "" : " (\(batch.sourceName))")", size: 11, weight: .regular)
                text("Current: \(st.dayLabel)  ·  Hatch \(st.hatchDate.mediumString)", size: 11, weight: .regular)
                if !batch.marking.isEmpty { text("Marking: \(batch.marking)", size: 11, weight: .regular) }
                rule()

                // Candling
                text("Candling sessions", size: 14, weight: .bold)
                let sessions = data.sessions(for: batch.id)
                if sessions.isEmpty {
                    text("No candling sessions recorded.", size: 11, weight: .regular, color: .gray)
                } else {
                    for s in sessions {
                        text("Day \(s.day) (\(s.date.shortString)): \(s.developingCount) developing · \(s.clearCount) clear · \(s.quitterCount) quitter", size: 11, weight: .regular, indent: 6)
                        if !s.note.isEmpty { text("Note: \(s.note)", size: 10, weight: .regular, color: .gray, indent: 12) }
                    }
                }
                rule()

                // Results
                text("Results", size: 14, weight: .bold)
                text("Fertility: \(results.fertilityPercent.pct0)  ·  Hatch of set: \(results.hatchOfSetPercent.pct0)  ·  Hatch of fertile: \(results.hatchOfFertilePercent.pct0)", size: 11, weight: .semibold)
                text("Set \(results.eggsSet) · Fertile \(results.fertile) · Hatched \(results.hatched) · Clear \(results.clear) · Quitters \(results.quitters) · Dead-in-shell \(results.deadInShell)", size: 11, weight: .regular)
                for tip in results.suggestions { text("• \(tip)", size: 10, weight: .regular, color: UIColor(white: 0.25, alpha: 1), indent: 6) }
                rule()

                // Air cell
                let cells = data.airCells(for: batch.id)
                if !cells.isEmpty {
                    text("Air-cell readings", size: 14, weight: .bold)
                    for m in cells {
                        let a = AirCellEngine.assess(day: m.day, actualPercent: m.sizePercent, species: batch.species)
                        text("Day \(m.day): \(Int(m.sizePercent))% (target \(Int(a.expectedPercent))%) — \(a.state.label)", size: 11, weight: .regular, indent: 6)
                    }
                    rule()
                }

                // Conditions
                let conds = data.conditions(for: batch.id)
                if !conds.isEmpty {
                    text("Conditions", size: 14, weight: .bold)
                    for c in conds.prefix(20) {
                        text("Day \(c.day): \(unit.fromCelsius(c.temperature).oneDecimal)\(unit.symbol) · \(Int(c.humidity))% RH", size: 11, weight: .regular, indent: 6)
                    }
                    rule()
                }

                text("Disclaimer: timings are indicative and depend on the bird species and your incubator. Always confirm development by candling.",
                     size: 9, weight: .regular, color: .gray)
            }
            return url
        } catch {
            print("PDF error: \(error)")
            return nil
        }
    }
}

// MARK: - Share sheet

import SwiftUI

struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]
    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }
    func updateUIViewController(_ vc: UIActivityViewController, context: Context) {}
}
