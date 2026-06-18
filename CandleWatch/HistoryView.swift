//
//  HistoryView.swift
//  CandleWatch
//
//  Screen 16 — activity feed: set / candled / cleared / lockdown / hatched.
//

import SwiftUI

struct HistoryView: View {
    @EnvironmentObject private var data: AppData
    @Environment(\.palette) private var p

    @State private var filter: HistoryEvent.Kind? = nil

    private var events: [HistoryEvent] {
        let all = data.history.sorted { $0.date > $1.date }
        if let f = filter { return all.filter { $0.kind == f } }
        return all
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                filterBar
                if events.isEmpty {
                    EmptyHint(icon: "clock.arrow.circlepath",
                              title: "No activity yet",
                              message: "Setting batches, candling, culling and hatching all show up here.")
                } else {
                    ForEach(events) { e in row(e) }
                }
            }
            .padding(16)
        }
        .background(ScreenBackground())
        .navigationTitle("History")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var filterBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                chip("All", nil)
                chip("Set", .set)
                chip("Candled", .candled)
                chip("Cleared", .cleared)
                chip("Lockdown", .lockdown)
                chip("Hatched", .hatched)
            }
        }
    }

    private func chip(_ label: String, _ kind: HistoryEvent.Kind?) -> some View {
        Button(action: { Haptics.tap(); filter = kind }) {
            Text(label)
                .font(AppFont.headline(13))
                .foregroundColor(filter == kind ? p.onGold : p.textPrimary)
                .padding(.horizontal, 13).padding(.vertical, 8)
                .background(Capsule().fill(filter == kind ? p.gold : p.card))
                .overlay(Capsule().stroke(filter == kind ? Color.clear : p.border, lineWidth: 1))
        }.buttonStyle(PlainButtonStyle())
    }

    private func row(_ e: HistoryEvent) -> some View {
        Card {
            HStack(spacing: 12) {
                Image(systemName: e.kind.icon)
                    .font(.system(size: 16)).foregroundColor(color(for: e.kind))
                    .frame(width: 34, height: 34)
                    .background(Circle().fill(color(for: e.kind).opacity(0.15)))
                VStack(alignment: .leading, spacing: 2) {
                    Text(e.title).font(AppFont.headline(14)).foregroundColor(p.textPrimary)
                    Text(e.detail).font(AppFont.body(12)).foregroundColor(p.textSecondary)
                }
                Spacer()
                Text(e.date.shortString).font(AppFont.body(11)).foregroundColor(p.textMuted)
            }
        }
    }

    private func color(for kind: HistoryEvent.Kind) -> Color {
        switch kind {
        case .set:      return p.gold
        case .candled:  return p.orange
        case .cleared:  return p.red
        case .lockdown: return p.warn
        case .hatched:  return p.green
        case .handoff:  return p.green
        }
    }
}
