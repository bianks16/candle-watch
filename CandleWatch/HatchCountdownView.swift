//
//  HatchCountdownView.swift
//  CandleWatch
//
//  Screen 01 — the home screen. Hero countdown for the soonest batch with a
//  progress ring, live/clear/quitter counts, lockdown countdown, next candling
//  day, and the primary actions. Other batches list below.
//

import SwiftUI

struct HatchCountdownView: View {
    @EnvironmentObject private var data: AppData
    @EnvironmentObject private var settings: AppSettings
    @EnvironmentObject private var notifications: NotificationManager
    @Environment(\.palette) private var p
    @Binding var tab: MainTab

    @State private var showAddBatch = false

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                if data.activeBatches.isEmpty {
                    emptyState
                } else {
                    if let hero = data.activeBatches.first {
                        heroCard(for: hero)
                    }
                    if data.activeBatches.count > 1 {
                        SectionHeader(title: "OTHER BATCHES")
                        ForEach(Array(data.activeBatches.dropFirst())) { batch in
                            NavigationLink(destination: BatchDetailView(batchId: batch.id)) {
                                miniBatchRow(batch)
                            }.buttonStyle(PlainButtonStyle())
                        }
                    }
                    disclaimer
                }
            }
            .padding(16)
        }
        .background(ScreenBackground())
        .navigationTitle("Hatch Countdown")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button(action: { Haptics.tap(); showAddBatch = true }) {
                    Image(systemName: "plus.circle.fill").foregroundColor(p.gold)
                }
            }
        }
        .sheet(isPresented: $showAddBatch) {
            AddBatchView().environmentObject(data).environmentObject(settings).environmentObject(notifications)
                .paletteFor(settings.theme.colorScheme ?? .dark)
        }
    }

    // MARK: Hero

    private func heroCard(for batch: Batch) -> some View {
        let st = IncubationEngine.status(for: batch)
        let dev = batch.eggs.filter { $0.classification == .developing }.count
        let clear = batch.eggs.filter { $0.classification == .clear }.count
        let quit = batch.eggs.filter { $0.classification == .quitter }.count

        return Card(padding: 18) {
            VStack(spacing: 16) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(batch.name).font(AppFont.title(20)).foregroundColor(p.textPrimary)
                        Text("\(batch.species.emoji) \(batch.species.label) · set \(batch.setDate.shortString)")
                            .font(AppFont.body(12)).foregroundColor(p.textSecondary)
                    }
                    Spacer()
                    StatusPill(text: st.phaseLabel,
                               color: st.isInLockdown ? p.warn : (st.isHatched ? p.green : p.gold),
                               icon: st.isInLockdown ? "lock.fill" : "flame.fill")
                }

                CountdownRingView(
                    progress: st.progress,
                    lockdownFraction: Double(st.lockdownDay) / Double(st.totalDays),
                    centerTop: st.isHatched ? "🐣" : "\(st.daysToHatch)",
                    centerBottom: st.isHatched ? "Hatch window" : "days to hatch")
                    .frame(width: 180, height: 180)
                    .padding(.vertical, 4)

                Text(st.dayLabel).font(AppFont.headline(15)).foregroundColor(p.gold)

                // Counts
                HStack(spacing: 10) {
                    StatTile(value: "\(dev)", label: "Developing", color: p.green, icon: "heart.fill")
                    StatTile(value: "\(clear)", label: "Clear", color: p.red, icon: "circle.dashed")
                    StatTile(value: "\(quit)", label: "Quitter", color: p.red, icon: "xmark.octagon")
                }

                // Key dates
                HStack(spacing: 10) {
                    infoChip(title: "Lockdown", value: st.daysToLockdown == 0 ? "Now" : "in \(st.daysToLockdown)d", color: p.warn)
                    if let nd = st.nextCandlingDay, let ndDate = st.nextCandlingDate {
                        infoChip(title: "Next candle", value: "Day \(nd) · \(ndDate.shortString)", color: p.gold)
                    } else {
                        infoChip(title: "Hatch", value: st.hatchDate.shortString, color: p.green)
                    }
                }

                // Actions
                VStack(spacing: 10) {
                    HStack(spacing: 10) {
                        NavigationLink(destination: CandleSessionView(batchId: batch.id,
                                                                      initialDay: st.nextCandlingDay ?? (st.currentDay > 0 ? st.currentDay : (batch.candlingDays.first ?? 7)))) {
                            actionLabel("Candle", "flashlight.on.fill", p.onGold, p.gold)
                        }.buttonStyle(PlainButtonStyle())

                        NavigationLink(destination: LockdownView(batchId: batch.id)) {
                            actionLabel("Lockdown", "lock.fill", p.onSecondary, p.card, bordered: true)
                        }.buttonStyle(PlainButtonStyle())
                    }
                    NavigationLink(destination: BatchDetailView(batchId: batch.id)) {
                        actionLabel("Open batch", "square.grid.2x2.fill", p.onSecondary, p.card, bordered: true)
                    }.buttonStyle(PlainButtonStyle())
                }
            }
        }
    }

    private func actionLabel(_ title: String, _ icon: String, _ fg: Color, _ bg: Color, bordered: Bool = false) -> some View {
        HStack(spacing: 7) {
            Image(systemName: icon)
            Text(title)
        }
        .font(AppFont.headline(15))
        .foregroundColor(fg)
        .frame(maxWidth: .infinity)
        .padding(.vertical, 13)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(bg)
                .overlay(RoundedRectangle(cornerRadius: 14).stroke(bordered ? p.border : Color.clear, lineWidth: 1))
        )
    }

    private func infoChip(title: String, value: String, color: Color) -> some View {
        VStack(spacing: 3) {
            Text(title).font(AppFont.body(11)).foregroundColor(p.textSecondary)
            Text(value).font(AppFont.headline(14)).foregroundColor(color)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .background(RoundedRectangle(cornerRadius: 12).fill(color.opacity(0.12)))
    }

    private func miniBatchRow(_ batch: Batch) -> some View {
        let st = IncubationEngine.status(for: batch)
        return Card {
            HStack(spacing: 12) {
                Text(batch.species.emoji).font(.system(size: 24))
                VStack(alignment: .leading, spacing: 2) {
                    Text(batch.name).font(AppFont.headline(15)).foregroundColor(p.textPrimary)
                    Text(st.dayLabel).font(AppFont.body(12)).foregroundColor(p.textSecondary)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    Text(st.isHatched ? "🐣" : "\(st.daysToHatch)d")
                        .font(AppFont.title(18)).foregroundColor(p.gold)
                    Text("to hatch").font(AppFont.body(10)).foregroundColor(p.textMuted)
                }
            }
        }
    }

    // MARK: Empty + disclaimer

    private var emptyState: some View {
        VStack(spacing: 18) {
            EggDiagramView(showVessels: true, showEmbryo: true, airCellPercent: 10, glow: 0.9)
                .frame(width: 140, height: 190)
                .padding(.top, 20)
            EmptyHint(icon: "tray.and.arrow.down.fill",
                      title: "No batches yet",
                      message: "Set your first batch of eggs to start the hatch countdown and candling checkpoints.")
            PrimaryButton(title: "Add Batch", icon: "plus") { showAddBatch = true }
        }
    }

    private var disclaimer: some View {
        Text("Indicative timings — exact days depend on the bird species and your incubator. Always confirm by candling.")
            .font(AppFont.body(11))
            .foregroundColor(p.textMuted)
            .multilineTextAlignment(.center)
            .padding(.top, 4)
    }
}
