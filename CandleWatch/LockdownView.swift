//
//  LockdownView.swift
//  CandleWatch
//
//  Screen 08 — the lockdown day. Stop turning, raise humidity, don't open the
//  incubator. Countdown to hatch + a confirmable checklist that logs lockdown.
//

import SwiftUI

struct LockdownView: View {
    @EnvironmentObject private var data: AppData
    @Environment(\.palette) private var p

    let batchId: UUID
    @State private var checks: Set<Int> = []

    private var batch: Batch? { data.batch(batchId) }

    private let items: [(String, String)] = [
        ("Stop turning", "Switch off the auto turner or stop hand-turning. The chick needs to settle into hatch position."),
        ("Raise humidity", "Increase humidity to ~65–75% to soften the membrane for hatching."),
        ("Don't open the lid", "Opening releases humidity and can shrink-wrap chicks. Leave it closed until most have hatched."),
        ("Lower egg trays / add liner", "Remove turning trays and add a non-slip liner so chicks don't splay.")
    ]

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                if let batch = batch {
                    let st = IncubationEngine.status(for: batch)
                    headerCard(st)
                    checklistCard
                    confirmCard(st)
                    Card {
                        VStack(alignment: .leading, spacing: 6) {
                            Label("After lockdown", systemImage: "bird.fill").font(AppFont.headline(15)).foregroundColor(p.gold)
                            Text("Pips usually appear around a day before hatch. Track them on the Hatch Window screen.")
                                .font(AppFont.body(13)).foregroundColor(p.textSecondary)
                        }
                    }
                } else {
                    EmptyHint(icon: "exclamationmark.triangle", title: "Batch not found", message: "")
                }
            }
            .padding(16)
        }
        .background(ScreenBackground())
        .navigationTitle("Lockdown")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func headerCard(_ st: IncubationStatus) -> some View {
        Card(padding: 18) {
            VStack(spacing: 14) {
                Image(systemName: st.isInLockdown || st.isHatched ? "lock.fill" : "lock.open.fill")
                    .font(.system(size: 34))
                    .foregroundColor(st.isInLockdown || st.isHatched ? p.warn : p.gold)
                    .glow(p.warn, radius: 14, opacity: 0.5)
                Text(lockdownStatusText(st)).font(AppFont.title(18)).foregroundColor(p.textPrimary)
                    .multilineTextAlignment(.center)
                HStack(spacing: 10) {
                    StatTile(value: "\(st.lockdownDay)", label: "Lockdown day", color: p.warn, icon: "lock.fill")
                    StatTile(value: st.isHatched ? "🐣" : "\(st.daysToHatch)", label: "Days to hatch", color: p.green, icon: "bird.fill")
                }
            }
            .frame(maxWidth: .infinity)
        }
    }

    private func lockdownStatusText(_ st: IncubationStatus) -> String {
        if st.isHatched { return "Hatch window — keep the lid closed until they're out." }
        if st.isInLockdown { return "In lockdown — turning off, humidity up, lid closed." }
        if st.daysToLockdown <= 1 { return "Lockdown is tomorrow — prep your checklist." }
        return "Lockdown in \(st.daysToLockdown) days (day \(st.lockdownDay))."
    }

    private var checklistCard: some View {
        Card {
            VStack(alignment: .leading, spacing: 0) {
                SectionHeader(title: "LOCKDOWN CHECKLIST")
                    .padding(.bottom, 8)
                ForEach(items.indices, id: \.self) { i in
                    Button(action: { toggle(i) }) {
                        HStack(alignment: .top, spacing: 12) {
                            Image(systemName: checks.contains(i) ? "checkmark.circle.fill" : "circle")
                                .font(.system(size: 20)).foregroundColor(checks.contains(i) ? p.green : p.textMuted)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(items[i].0).font(AppFont.headline(15)).foregroundColor(p.textPrimary)
                                Text(items[i].1).font(AppFont.body(12)).foregroundColor(p.textSecondary)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                            Spacer()
                        }
                        .padding(.vertical, 8)
                    }.buttonStyle(PlainButtonStyle())
                    if i != items.count - 1 { Divider().background(p.divider) }
                }
            }
        }
    }

    private func confirmCard(_ st: IncubationStatus) -> some View {
        Group {
            if data.lockdownLogged(for: batchId) {
                Card {
                    HStack {
                        Image(systemName: "checkmark.seal.fill").foregroundColor(p.green)
                        Text("Lockdown confirmed for this batch.").font(AppFont.body(14)).foregroundColor(p.textSecondary)
                        Spacer()
                    }
                }
            } else {
                PrimaryButton(title: "Confirm lockdown started", icon: "lock.fill",
                              enabled: checks.count == items.count) {
                    data.confirmLockdown(batchId: batchId)
                    Haptics.success()
                }
            }
        }
    }

    private func toggle(_ i: Int) {
        Haptics.tap()
        if checks.contains(i) { checks.remove(i) } else { checks.insert(i) }
    }
}
