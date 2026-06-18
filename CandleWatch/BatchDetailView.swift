//
//  BatchDetailView.swift
//  CandleWatch
//
//  Screen 13 — the per-batch hub. Countdown summary plus links to every
//  batch-scoped screen, recent candling sessions, and edit/archive/delete.
//

import SwiftUI

struct BatchDetailView: View {
    @EnvironmentObject private var data: AppData
    @EnvironmentObject private var settings: AppSettings
    @EnvironmentObject private var notifications: NotificationManager
    @Environment(\.palette) private var p
    @Environment(\.presentationMode) private var presentation

    let batchId: UUID
    @State private var showEdit = false
    @State private var showDeleteAlert = false

    private var batch: Batch? { data.batch(batchId) }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                if let batch = batch {
                    summary(batch)
                    toolsGrid(batch)
                    sessionsCard(batch)
                    manageCard(batch)
                } else {
                    EmptyHint(icon: "exclamationmark.triangle", title: "Batch not found", message: "It may have been deleted.")
                }
            }
            .padding(16)
        }
        .background(ScreenBackground())
        .navigationTitle(batch?.name ?? "Batch")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button(action: { Haptics.tap(); showEdit = true }) {
                    Image(systemName: "square.and.pencil").foregroundColor(p.gold)
                }
            }
        }
        .sheet(isPresented: $showEdit) {
            if let batch = batch {
                AddBatchView(editing: batch)
                    .environmentObject(data).environmentObject(settings).environmentObject(notifications)
                    .paletteFor(settings.theme.colorScheme ?? .dark)
            }
        }
        .alert(isPresented: $showDeleteAlert) {
            Alert(title: Text("Delete batch?"),
                  message: Text("This removes the batch and all its sessions, photos and logs."),
                  primaryButton: .destructive(Text("Delete")) {
                      if let batch = batch {
                          data.deleteBatch(batch, notifications: notifications)
                          presentation.wrappedValue.dismiss()
                      }
                  },
                  secondaryButton: .cancel())
        }
    }

    // MARK: Summary

    private func summary(_ batch: Batch) -> some View {
        let st = IncubationEngine.status(for: batch)
        let dev = batch.eggs.filter { $0.classification == .developing }.count
        let clear = batch.eggs.filter { $0.classification == .clear }.count
        let quit = batch.eggs.filter { $0.classification == .quitter }.count
        return Card(padding: 18) {
            VStack(spacing: 14) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("\(batch.species.emoji) \(batch.species.label)")
                            .font(AppFont.headline(15)).foregroundColor(p.textPrimary)
                        Text("Set \(batch.setDate.mediumString)")
                            .font(AppFont.body(12)).foregroundColor(p.textSecondary)
                        if !batch.sourceName.isEmpty {
                            Text("\(batch.source.label): \(batch.sourceName)")
                                .font(AppFont.body(12)).foregroundColor(p.textMuted)
                        }
                    }
                    Spacer()
                    StatusPill(text: st.phaseLabel, color: st.isInLockdown ? p.warn : p.gold)
                }
                CountdownRingView(progress: st.progress,
                                  lockdownFraction: Double(st.lockdownDay) / Double(st.totalDays),
                                  centerTop: st.isHatched ? "🐣" : "\(st.daysToHatch)",
                                  centerBottom: st.isHatched ? "hatch window" : "days to hatch")
                    .frame(width: 160, height: 160)
                Text(st.dayLabel).font(AppFont.headline(15)).foregroundColor(p.gold)
                HStack(spacing: 10) {
                    StatTile(value: "\(dev)", label: "Developing", color: p.green)
                    StatTile(value: "\(clear)", label: "Clear", color: p.red)
                    StatTile(value: "\(quit)", label: "Quitter", color: p.red)
                    StatTile(value: "\(data.hatchedCount(for: batchId))", label: "Hatched", color: p.gold)
                }
            }
        }
    }

    // MARK: Tools grid

    private func toolsGrid(_ batch: Batch) -> some View {
        let st = IncubationEngine.status(for: batch)
        let candleDay = st.nextCandlingDay ?? (st.currentDay > 0 ? st.currentDay : (batch.candlingDays.first ?? 7))
        return LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
            tool("Candle", "flashlight.on.fill", p.gold, CandleSessionView(batchId: batchId, initialDay: candleDay))
            tool("Air Cell", "drop.fill", p.warn, AirCellTrackerView(batchId: batchId))
            tool("Cull Clears", "trash.fill", p.red, CullClearsView(batchId: batchId))
            tool("Turning", "arrow.triangle.2.circlepath", p.orange, TurningLogView(batchId: batchId))
            tool("Lockdown", "lock.fill", p.warn, LockdownView(batchId: batchId))
            tool("Hatch", "bird.fill", p.green, HatchWindowView(batchId: batchId))
            tool("Results", "chart.pie.fill", p.gold, HatchResultsView(batchId: batchId))
            tool("Conditions", "thermometer.medium", p.orange, IncubatorConditionsView(batchId: batchId))
            tool("Photos", "photo.fill", p.gold, MarkerPhotoView(batchId: batchId))
            tool("Brooder", "arrow.right.circle.fill", p.green, PostHatchHandoffView(batchId: batchId))
            tool("Guide", "book.fill", p.gold, WhatToLookForView())
            tool("Report", "doc.text.fill", p.orange, ReportsView(batchId: batchId))
        }
    }

    private func tool<Destination: View>(_ title: String, _ icon: String, _ tint: Color, _ destination: Destination) -> some View {
        NavigationLink(destination: destination) {
            VStack(spacing: 8) {
                Image(systemName: icon).font(.system(size: 20)).foregroundColor(tint)
                Text(title).font(AppFont.headline(13)).foregroundColor(p.textPrimary)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(RoundedRectangle(cornerRadius: 14).fill(p.card))
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(p.border, lineWidth: 1))
        }.buttonStyle(PlainButtonStyle())
    }

    // MARK: Sessions

    private func sessionsCard(_ batch: Batch) -> some View {
        let sessions = data.sessions(for: batchId)
        return Group {
            if !sessions.isEmpty {
                Card {
                    VStack(alignment: .leading, spacing: 0) {
                        SectionHeader(title: "CANDLING SESSIONS").padding(.bottom, 8)
                        ForEach(sessions) { s in
                            HStack {
                                Text("Day \(s.day)").font(AppFont.headline(14)).foregroundColor(p.gold).frame(width: 60, alignment: .leading)
                                HStack(spacing: 8) {
                                    StatusPill(text: "\(s.developingCount)", color: p.green, icon: "heart.fill")
                                    StatusPill(text: "\(s.clearCount)", color: p.red, icon: "circle.dashed")
                                    StatusPill(text: "\(s.quitterCount)", color: p.red, icon: "xmark.octagon")
                                }
                                Spacer()
                                Text(s.date.shortString).font(AppFont.body(11)).foregroundColor(p.textMuted)
                            }
                            .padding(.vertical, 8)
                            if s.id != sessions.last?.id { Divider().background(p.divider) }
                        }
                    }
                }
            }
        }
    }

    // MARK: Manage

    private func manageCard(_ batch: Batch) -> some View {
        VStack(spacing: 10) {
            SecondaryButton(title: batch.archived ? "Unarchive batch" : "Archive batch",
                            icon: batch.archived ? "tray.and.arrow.up" : "archivebox") {
                data.setArchived(batch, archived: !batch.archived, notifications: notifications)
            }
            CullButton(title: "Delete batch", icon: "trash.fill") { showDeleteAlert = true }
        }
    }
}
