//
//  CullClearsView.swift
//  CandleWatch
//
//  Screen 06 — remove infertile (clear) and dead (quitter) eggs so they don't
//  spoil or burst. Lists eggs flagged for culling; mark each "removed".
//

import SwiftUI

struct CullClearsView: View {
    @EnvironmentObject private var data: AppData
    @Environment(\.palette) private var p

    let batchId: UUID
    private var batch: Batch? { data.batch(batchId) }

    private var toCull: [EggRecord] {
        batch?.eggs.filter { $0.classification.shouldCull && !$0.culled } ?? []
    }
    private var removed: [EggRecord] {
        batch?.eggs.filter { $0.culled } ?? []
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                Card {
                    HStack(spacing: 14) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .font(.system(size: 22)).foregroundColor(p.red)
                        Text("Remove clears and quitters promptly — they can rot or explode and contaminate good eggs.")
                            .font(AppFont.body(13)).foregroundColor(p.textSecondary)
                    }
                }

                if toCull.isEmpty && removed.isEmpty {
                    EmptyHint(icon: "checkmark.seal.fill",
                              title: "Nothing to cull",
                              message: "Eggs you mark as clear or quitter during candling show up here for removal.")
                } else {
                    if !toCull.isEmpty {
                        SectionHeader(title: "TO REMOVE (\(toCull.count))")
                        ForEach(toCull) { egg in cullRow(egg) }
                    }
                    if !removed.isEmpty {
                        SectionHeader(title: "REMOVED (\(removed.count))")
                        ForEach(removed) { egg in removedRow(egg) }
                    }
                }
            }
            .padding(16)
        }
        .background(ScreenBackground())
        .navigationTitle("Cull Clears")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func cullRow(_ egg: EggRecord) -> some View {
        Card {
            HStack(spacing: 12) {
                Image(systemName: egg.classification.icon).font(.system(size: 18)).foregroundColor(p.red).frame(width: 26)
                VStack(alignment: .leading, spacing: 2) {
                    Text(egg.displayName).font(AppFont.headline(15)).foregroundColor(p.textPrimary)
                    Text(egg.classification.label).font(AppFont.body(12)).foregroundColor(p.red)
                }
                Spacer()
                Button(action: { Haptics.warning(); data.setEggCulled(batchId: batchId, eggId: egg.id, culled: true) }) {
                    Text("Removed")
                        .font(AppFont.headline(13)).foregroundColor(p.onRed)
                        .padding(.horizontal, 14).padding(.vertical, 8)
                        .background(Capsule().fill(p.red))
                }.buttonStyle(PlainButtonStyle())
            }
        }
    }

    private func removedRow(_ egg: EggRecord) -> some View {
        Card {
            HStack(spacing: 12) {
                Image(systemName: "checkmark.circle.fill").font(.system(size: 18)).foregroundColor(p.green).frame(width: 26)
                VStack(alignment: .leading, spacing: 2) {
                    Text(egg.displayName).font(AppFont.headline(15)).foregroundColor(p.textMuted)
                    Text("\(egg.classification.label) · removed").font(AppFont.body(12)).foregroundColor(p.textMuted)
                }
                Spacer()
                Button(action: { Haptics.tap(); data.setEggCulled(batchId: batchId, eggId: egg.id, culled: false) }) {
                    Text("Undo").font(AppFont.headline(13)).foregroundColor(p.gold)
                }.buttonStyle(PlainButtonStyle())
            }
        }
    }
}
