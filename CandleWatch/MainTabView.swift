//
//  MainTabView.swift
//  CandleWatch
//
//  Custom themed tab bar with five tabs. Batch Detail is the per-batch hub
//  that links to every batch-scoped screen.
//

import SwiftUI

enum MainTab: Int, CaseIterable {
    case hatch, candle, guide, records, settings
    var title: String {
        switch self {
        case .hatch: return "Hatch"
        case .candle: return "Candle"
        case .guide: return "Guide"
        case .records: return "Records"
        case .settings: return "Settings"
        }
    }
    var icon: String {
        switch self {
        case .hatch: return "flame.fill"
        case .candle: return "flashlight.on.fill"
        case .guide: return "book.fill"
        case .records: return "chart.bar.doc.horizontal.fill"
        case .settings: return "gearshape.fill"
        }
    }
}

struct MainTabView: View {
    @Environment(\.palette) private var p
    @State private var tab: MainTab = .hatch

    var body: some View {
        ZStack(alignment: .bottom) {
            ScreenBackground()

            Group {
                switch tab {
                case .hatch:    NavWrap { HatchCountdownView(tab: $tab) }
                case .candle:   NavWrap { CandleHubView(tab: $tab) }
                case .guide:    NavWrap { WhatToLookForView() }
                case .records:  NavWrap { RecordsHubView() }
                case .settings: NavWrap { SettingsView() }
                }
            }
            .padding(.bottom, 64)

            CustomTabBar(tab: $tab)
        }
    }
}

/// NavigationView wrapper forced to a stack (no iPad split).
struct NavWrap<Content: View>: View {
    @ViewBuilder var content: () -> Content
    var body: some View {
        NavigationView { content() }
            .navigationViewStyle(StackNavigationViewStyle())
    }
}

// MARK: - Custom tab bar

struct CustomTabBar: View {
    @Environment(\.palette) private var p
    @Binding var tab: MainTab

    var body: some View {
        HStack(spacing: 0) {
            ForEach(MainTab.allCases, id: \.rawValue) { t in
                Button(action: {
                    Haptics.tap()
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) { tab = t }
                }) {
                    VStack(spacing: 4) {
                        Image(systemName: t.icon)
                            .font(.system(size: 18, weight: .semibold))
                        Text(t.title).font(AppFont.body(10))
                    }
                    .foregroundColor(tab == t ? p.gold : p.textMuted)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 10)
                    .padding(.bottom, 6)
                    .background(
                        VStack {
                            Capsule()
                                .fill(tab == t ? p.gold : Color.clear)
                                .frame(width: 24, height: 3)
                            Spacer()
                        }
                    )
                }
                .buttonStyle(PlainButtonStyle())
            }
        }
        .padding(.top, 2)
        .background(
            p.bgDeep
                .overlay(Rectangle().fill(p.divider).frame(height: 1), alignment: .top)
                .ignoresSafeArea(edges: .bottom)
        )
    }
}

// MARK: - Candle hub

struct CandleHubView: View {
    @EnvironmentObject private var data: AppData
    @Environment(\.palette) private var p
    @Binding var tab: MainTab

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                if data.activeBatches.isEmpty {
                    EmptyHint(icon: "flashlight.on.fill",
                              title: "No batches yet",
                              message: "Add a batch on the Hatch tab to start candling sessions.")
                    PrimaryButton(title: "Go to Hatch", icon: "flame.fill") { tab = .hatch }
                        .padding(.horizontal, 4)
                } else {
                    SectionHeader(title: "PICK A BATCH TO CANDLE",
                                  subtitle: "Record each egg as developing, clear, or quitter.")
                    ForEach(data.activeBatches) { batch in
                        let st = IncubationEngine.status(for: batch)
                        NavigationLink(destination: CandleSessionView(batchId: batch.id,
                                                                      initialDay: st.nextCandlingDay ?? (st.currentDay > 0 ? st.currentDay : (batch.candlingDays.first ?? 7)))) {
                            CandleBatchRow(batch: batch, status: st)
                        }
                        .buttonStyle(PlainButtonStyle())
                    }

                    NavigationLink(destination: WhatToLookForView()) {
                        infoRow(icon: "book.fill", title: "What to look for", subtitle: "Stage-by-stage candling guide")
                    }
                    .buttonStyle(PlainButtonStyle())
                }
            }
            .padding(16)
        }
        .background(ScreenBackground())
        .navigationTitle("Candle")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func infoRow(icon: String, title: String, subtitle: String) -> some View {
        Card {
            HStack(spacing: 12) {
                Image(systemName: icon).font(.system(size: 18)).foregroundColor(p.gold).frame(width: 30)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(AppFont.headline(15)).foregroundColor(p.textPrimary)
                    Text(subtitle).font(AppFont.body(12)).foregroundColor(p.textSecondary)
                }
                Spacer()
                Image(systemName: "chevron.right").foregroundColor(p.textMuted)
            }
        }
    }
}

struct CandleBatchRow: View {
    @Environment(\.palette) private var p
    @EnvironmentObject private var data: AppData
    let batch: Batch
    let status: IncubationStatus

    var body: some View {
        Card {
            HStack(spacing: 12) {
                Text(batch.species.emoji).font(.system(size: 28))
                VStack(alignment: .leading, spacing: 3) {
                    Text(batch.name).font(AppFont.headline(16)).foregroundColor(p.textPrimary)
                    Text(status.dayLabel).font(AppFont.body(12)).foregroundColor(p.textSecondary)
                    HStack(spacing: 6) {
                        StatusPill(text: "\(developing) dev", color: p.green)
                        StatusPill(text: "\(clears) clear", color: p.red)
                    }
                }
                Spacer()
                VStack(spacing: 2) {
                    if let nd = status.nextCandlingDay {
                        Text("Day \(nd)").font(AppFont.title(18)).foregroundColor(p.gold)
                        Text("candle").font(AppFont.body(10)).foregroundColor(p.textMuted)
                    } else {
                        Image(systemName: "flashlight.on.fill").foregroundColor(p.gold)
                    }
                }
            }
        }
    }

    private var developing: Int { batch.eggs.filter { $0.classification == .developing }.count }
    private var clears: Int { batch.eggs.filter { $0.classification == .clear || $0.classification == .quitter }.count }
}

// MARK: - Records hub

struct RecordsHubView: View {
    @EnvironmentObject private var data: AppData
    @Environment(\.palette) private var p

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                SectionHeader(title: "ANALYTICS")
                NavigationLink(destination: ReportsView()) {
                    row(icon: "doc.text.fill", title: "Reports", subtitle: "Incubation report & PDF export", tint: p.gold)
                }.buttonStyle(PlainButtonStyle())
                NavigationLink(destination: HistoryView()) {
                    row(icon: "clock.arrow.circlepath", title: "History", subtitle: "Set · candled · cleared · hatched", tint: p.orange)
                }.buttonStyle(PlainButtonStyle())
                NavigationLink(destination: RemindersView()) {
                    row(icon: "bell.fill", title: "Reminders", subtitle: "Scheduled candling & lockdown alerts", tint: p.warn)
                }.buttonStyle(PlainButtonStyle())

                SectionHeader(title: "BATCHES")
                if data.batches.isEmpty {
                    EmptyHint(icon: "tray", title: "No batches", message: "Your batches and their results appear here.")
                } else {
                    ForEach(data.batches.sorted { $0.setDate > $1.setDate }) { batch in
                        NavigationLink(destination: BatchDetailView(batchId: batch.id)) {
                            batchRow(batch)
                        }.buttonStyle(PlainButtonStyle())
                    }
                }
            }
            .padding(16)
        }
        .background(ScreenBackground())
        .navigationTitle("Records")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func row(icon: String, title: String, subtitle: String, tint: Color) -> some View {
        Card {
            HStack(spacing: 12) {
                Image(systemName: icon).font(.system(size: 18)).foregroundColor(tint).frame(width: 30)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(AppFont.headline(15)).foregroundColor(p.textPrimary)
                    Text(subtitle).font(AppFont.body(12)).foregroundColor(p.textSecondary)
                }
                Spacer()
                Image(systemName: "chevron.right").foregroundColor(p.textMuted)
            }
        }
    }

    private func batchRow(_ batch: Batch) -> some View {
        let st = IncubationEngine.status(for: batch)
        return Card {
            HStack(spacing: 12) {
                Text(batch.species.emoji).font(.system(size: 24))
                VStack(alignment: .leading, spacing: 2) {
                    Text(batch.name).font(AppFont.headline(15)).foregroundColor(p.textPrimary)
                    Text("\(batch.eggCount) eggs · set \(batch.setDate.shortString)")
                        .font(AppFont.body(12)).foregroundColor(p.textSecondary)
                }
                Spacer()
                StatusPill(text: st.phaseLabel,
                           color: batch.archived ? p.textMuted : (st.isInLockdown ? p.warn : p.gold))
            }
        }
    }
}
