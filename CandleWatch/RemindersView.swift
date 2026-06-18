//
//  RemindersView.swift
//  CandleWatch
//
//  Screen 17 — scheduled reminders: candling days, lockdown (stop-turning),
//  expected hatch, brooder handoff. Lists real pending UNUserNotifications.
//

import SwiftUI
import UserNotifications

struct RemindersView: View {
    @EnvironmentObject private var data: AppData
    @EnvironmentObject private var settings: AppSettings
    @EnvironmentObject private var notifications: NotificationManager
    @Environment(\.palette) private var p

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                statusCard
                togglesCard
                pendingCard
            }
            .padding(16)
        }
        .background(ScreenBackground())
        .navigationTitle("Reminders")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { notifications.refreshAuthStatus() }
    }

    private var statusCard: some View {
        Card {
            HStack(spacing: 14) {
                Image(systemName: notifications.authorized ? "bell.fill" : "bell.slash.fill")
                    .font(.system(size: 22)).foregroundColor(notifications.authorized ? p.green : p.red)
                VStack(alignment: .leading, spacing: 3) {
                    Text(notifications.authorized ? "Notifications on" : "Notifications off")
                        .font(AppFont.headline(15)).foregroundColor(p.textPrimary)
                    Text(notifications.authorized ? "You'll be reminded on candling and lockdown days."
                                                  : "Enable notifications to get candling and hatch alerts.")
                        .font(AppFont.body(12)).foregroundColor(p.textSecondary)
                }
                Spacer()
            }
        }
    }

    private var togglesCard: some View {
        Card {
            VStack(alignment: .leading, spacing: 12) {
                Toggle(isOn: Binding(get: { settings.notificationsEnabled },
                                     set: { v in settings.notificationsEnabled = v; applyToggle(v) })) {
                    Text("Batch reminders").font(AppFont.body(15)).foregroundColor(p.textPrimary)
                }.toggleStyle(SwitchToggleStyle(tint: p.gold))

                Divider().background(p.divider)

                if !notifications.authorized {
                    SecondaryButton(title: "Allow notifications", icon: "bell.badge.fill") {
                        notifications.requestAuthorization { _ in rescheduleAll() }
                    }
                }
                SecondaryButton(title: "Reschedule all batches", icon: "arrow.clockwise") {
                    rescheduleAll()
                }
            }
        }
    }

    private var pendingCard: some View {
        Group {
            if notifications.pending.isEmpty {
                EmptyHint(icon: "bell.slash",
                          title: "No scheduled reminders",
                          message: "Add a batch (with reminders on) to schedule candling, lockdown and hatch alerts.")
            } else {
                VStack(spacing: 12) {
                    SectionHeader(title: "UPCOMING (\(notifications.pending.count))")
                    ForEach(notifications.pending, id: \.identifier) { req in
                        row(req)
                    }
                }
            }
        }
    }

    private func row(_ req: UNNotificationRequest) -> some View {
        let date = (req.trigger as? UNCalendarNotificationTrigger)?.nextTriggerDate()
        return Card {
            HStack(spacing: 12) {
                Image(systemName: icon(for: req.identifier)).font(.system(size: 16))
                    .foregroundColor(p.gold).frame(width: 30)
                VStack(alignment: .leading, spacing: 2) {
                    Text(req.content.title).font(AppFont.headline(14)).foregroundColor(p.textPrimary)
                    Text(req.content.body).font(AppFont.body(12)).foregroundColor(p.textSecondary).lineLimit(2)
                }
                Spacer()
                if let date = date {
                    Text(date.shortString).font(AppFont.body(11)).foregroundColor(p.textMuted)
                }
            }
        }
    }

    private func icon(for id: String) -> String {
        if id.contains("candle") { return "flashlight.on.fill" }
        if id.contains("lockdown") { return "lock.fill" }
        if id.contains("hatch") { return "bird.fill" }
        if id.contains("brooder") { return "arrow.right.circle.fill" }
        return "bell.fill"
    }

    private func applyToggle(_ enabled: Bool) {
        if enabled { rescheduleAll() }
        else { notifications.cancelAll() }
    }

    private func rescheduleAll() {
        for batch in data.batches where !batch.archived {
            notifications.scheduleBatch(batch, enabled: settings.notificationsEnabled)
        }
        notifications.refreshPending()
    }
}
