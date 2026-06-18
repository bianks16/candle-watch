//
//  SettingsView.swift
//  CandleWatch
//
//  Screen 18 — every control fully wired: theme (applies app-wide), default
//  species & candling days, temperature unit, conditions logging, notifications,
//  backup/export, erase, and replay onboarding.
//

import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var data: AppData
    @EnvironmentObject private var settings: AppSettings
    @EnvironmentObject private var notifications: NotificationManager
    @Environment(\.palette) private var p

    @State private var shareURL: URL? = nil
    @State private var showShare = false
    @State private var showEraseAlert = false
    @State private var savedFlash = false

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                themeCard
                defaultsCard
                unitsCard
                behaviourCard
                dataCard
                aboutCard
            }
            .padding(16)
        }
        .background(ScreenBackground())
        .navigationTitle("Settings")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showShare) { if let url = shareURL { ShareSheet(items: [url]) } }
        .alert(isPresented: $showEraseAlert) {
            Alert(title: Text("Erase all data?"),
                  message: Text("This permanently deletes all batches, logs and photos."),
                  primaryButton: .destructive(Text("Erase")) {
                      data.eraseAll(notifications: notifications)
                      Haptics.warning()
                  },
                  secondaryButton: .cancel())
        }
    }

    // MARK: Theme

    private var themeCard: some View {
        Card {
            VStack(alignment: .leading, spacing: 12) {
                SectionHeader(title: "APPEARANCE")
                HStack(spacing: 10) {
                    ForEach(AppTheme.allCases) { t in
                        Button(action: { Haptics.tap(); withAnimation { settings.theme = t } }) {
                            VStack(spacing: 8) {
                                Image(systemName: t.icon).font(.system(size: 18))
                                Text(t.label).font(AppFont.headline(13))
                            }
                            .foregroundColor(settings.theme == t ? p.onGold : p.textPrimary)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(RoundedRectangle(cornerRadius: 14).fill(settings.theme == t ? p.gold : p.bgSoft))
                            .overlay(RoundedRectangle(cornerRadius: 14).stroke(settings.theme == t ? Color.clear : p.border, lineWidth: 1))
                        }.buttonStyle(PlainButtonStyle())
                    }
                }
                Text("Dark is the candling default; switch any time.")
                    .font(AppFont.body(12)).foregroundColor(p.textMuted)
            }
        }
    }

    // MARK: Defaults

    private var defaultsCard: some View {
        Card {
            VStack(alignment: .leading, spacing: 12) {
                SectionHeader(title: "BATCH DEFAULTS", subtitle: "Used when you add a new batch")
                Text("Default species").font(AppFont.headline(13)).foregroundColor(p.textSecondary)
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 96))], spacing: 8) {
                    ForEach(Species.allCases) { s in
                        Button(action: {
                            Haptics.tap(); settings.defaultSpecies = s
                            settings.defaultCandlingDays = s.defaultCandlingDays
                        }) {
                            HStack(spacing: 6) {
                                Text(s.emoji); Text(s.label).font(AppFont.headline(13))
                            }
                            .foregroundColor(s == settings.defaultSpecies ? p.onGold : p.textPrimary)
                            .padding(.horizontal, 12).padding(.vertical, 9)
                            .background(Capsule().fill(s == settings.defaultSpecies ? p.gold : p.bgSoft))
                            .overlay(Capsule().stroke(s == settings.defaultSpecies ? Color.clear : p.border, lineWidth: 1))
                        }.buttonStyle(PlainButtonStyle())
                    }
                }
                Text("Candling days: \(settings.defaultCandlingDays.map(String.init).joined(separator: " / "))  ·  Lockdown day \(settings.defaultSpecies.lockdownDay)")
                    .font(AppFont.body(12)).foregroundColor(p.gold)

                Divider().background(p.divider)
                Text("Default egg colour").font(AppFont.headline(13)).foregroundColor(p.textSecondary)
                HStack(spacing: 8) {
                    ForEach(EggColor.allCases) { c in
                        Button(action: { Haptics.tap(); settings.defaultEggColor = c }) {
                            Text(c.label).font(AppFont.headline(13))
                                .foregroundColor(c == settings.defaultEggColor ? p.onGold : p.textPrimary)
                                .frame(maxWidth: .infinity).padding(.vertical, 10)
                                .background(RoundedRectangle(cornerRadius: 12).fill(c == settings.defaultEggColor ? p.gold : p.bgSoft))
                                .overlay(RoundedRectangle(cornerRadius: 12).stroke(c == settings.defaultEggColor ? Color.clear : p.border, lineWidth: 1))
                        }.buttonStyle(PlainButtonStyle())
                    }
                }
            }
        }
    }

    // MARK: Units

    private var unitsCard: some View {
        Card {
            VStack(alignment: .leading, spacing: 12) {
                SectionHeader(title: "UNITS")
                HStack(spacing: 10) {
                    ForEach(TempUnit.allCases) { u in
                        Button(action: { Haptics.tap(); settings.tempUnit = u }) {
                            Text(u == .celsius ? "Celsius (°C)" : "Fahrenheit (°F)")
                                .font(AppFont.headline(14))
                                .foregroundColor(u == settings.tempUnit ? p.onGold : p.textPrimary)
                                .frame(maxWidth: .infinity).padding(.vertical, 12)
                                .background(RoundedRectangle(cornerRadius: 12).fill(u == settings.tempUnit ? p.gold : p.bgSoft))
                                .overlay(RoundedRectangle(cornerRadius: 12).stroke(u == settings.tempUnit ? Color.clear : p.border, lineWidth: 1))
                        }.buttonStyle(PlainButtonStyle())
                    }
                }
            }
        }
    }

    // MARK: Behaviour

    private var behaviourCard: some View {
        Card {
            VStack(alignment: .leading, spacing: 14) {
                SectionHeader(title: "BEHAVIOUR")
                Toggle(isOn: Binding(get: { settings.conditionsLoggingEnabled },
                                     set: { settings.conditionsLoggingEnabled = $0 })) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Conditions logging").font(AppFont.body(15)).foregroundColor(p.textPrimary)
                        Text("Show temperature & humidity tools on batches").font(AppFont.body(11)).foregroundColor(p.textSecondary)
                    }
                }.toggleStyle(SwitchToggleStyle(tint: p.gold))

                Divider().background(p.divider)

                Toggle(isOn: Binding(get: { settings.notificationsEnabled },
                                     set: { v in
                                         settings.notificationsEnabled = v
                                         if v {
                                             notifications.requestAuthorization { _ in reschedule() }
                                         } else {
                                             notifications.cancelAll()
                                         }
                                     })) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Reminders").font(AppFont.body(15)).foregroundColor(p.textPrimary)
                        Text("Candling, lockdown, hatch & brooder alerts").font(AppFont.body(11)).foregroundColor(p.textSecondary)
                    }
                }.toggleStyle(SwitchToggleStyle(tint: p.gold))
            }
        }
    }

    // MARK: Data

    private var dataCard: some View {
        Card {
            VStack(alignment: .leading, spacing: 12) {
                SectionHeader(title: "DATA")
                SecondaryButton(title: "Backup / Export data", icon: "square.and.arrow.up") { exportBackup() }
                if savedFlash {
                    Label("Backup ready to share", systemImage: "checkmark.circle.fill")
                        .font(AppFont.body(13)).foregroundColor(p.green)
                }
                Button(action: { Haptics.tap(); settings.resetOnboarding() }) {
                    HStack {
                        Image(systemName: "arrow.counterclockwise"); Text("Replay onboarding")
                    }
                    .font(AppFont.headline(15)).foregroundColor(p.gold)
                    .frame(maxWidth: .infinity).padding(.vertical, 13)
                    .background(RoundedRectangle(cornerRadius: 14).fill(p.gold.opacity(0.12)))
                }.buttonStyle(PlainButtonStyle())
                CullButton(title: "Erase all data", icon: "trash.fill") { showEraseAlert = true }
            }
        }
    }

    private var aboutCard: some View {
        Card {
            VStack(alignment: .leading, spacing: 8) {
                SectionHeader(title: "ABOUT")
                Text("Candle Watch").font(AppFont.headline(15)).foregroundColor(p.textPrimary)
                Text("A candling & hatch-control companion for any incubator. All data stays on your device.")
                    .font(AppFont.body(12)).foregroundColor(p.textSecondary)
                Text("Indicative timings only — exact days depend on the bird species and your setup. Always confirm by candling.")
                    .font(AppFont.body(11)).foregroundColor(p.textMuted)
            }
        }
    }

    // MARK: Actions

    private func exportBackup() {
        if let url = data.exportBackup() {
            shareURL = url
            Haptics.success()
            withAnimation { savedFlash = true }
            showShare = true
            DispatchQueue.main.asyncAfter(deadline: .now() + 2) { withAnimation { savedFlash = false } }
        }
    }

    private func reschedule() {
        for batch in data.batches where !batch.archived {
            notifications.scheduleBatch(batch, enabled: settings.notificationsEnabled)
        }
    }
}
