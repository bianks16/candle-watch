//
//  NotificationManager.swift
//  CandleWatch
//
//  Real UNUserNotificationCenter scheduling for candling days, the lockdown
//  (stop-turning) day, expected hatch, and brooder handoff. Stable per-batch
//  id prefixes make cancellation surgical when a batch is deleted/edited.
//

import UserNotifications
import SwiftUI

final class NotificationManager: ObservableObject {
    @Published var authorized: Bool = false
    @Published var pending: [UNNotificationRequest] = []

    private let center = UNUserNotificationCenter.current()

    init() { refreshAuthStatus() }

    // MARK: Authorization

    func requestAuthorization(_ completion: ((Bool) -> Void)? = nil) {
        center.requestAuthorization(options: [.alert, .sound, .badge]) { granted, _ in
            DispatchQueue.main.async {
                self.authorized = granted
                self.refreshPending()
                completion?(granted)
            }
        }
    }

    func refreshAuthStatus() {
        center.getNotificationSettings { settings in
            DispatchQueue.main.async {
                self.authorized = settings.authorizationStatus == .authorized
                    || settings.authorizationStatus == .provisional
                self.refreshPending()
            }
        }
    }

    func refreshPending() {
        center.getPendingNotificationRequests { reqs in
            func trigDate(_ r: UNNotificationRequest) -> Date {
                (r.trigger as? UNCalendarNotificationTrigger)?.nextTriggerDate() ?? .distantFuture
            }
            let sorted = reqs.sorted { trigDate($0) < trigDate($1) }
            DispatchQueue.main.async { self.pending = sorted }
        }
    }

    // MARK: Generic scheduling

    /// Schedules (or replaces) a notification at `date`. Past dates are skipped.
    func schedule(id: String, title: String, body: String, date: Date) {
        guard date > Date() else { return }
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default

        let comps = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: date)
        let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
        let request = UNNotificationRequest(identifier: id, content: content, trigger: trigger)
        center.add(request) { _ in DispatchQueue.main.async { self.refreshPending() } }
    }

    func cancel(ids: [String]) {
        center.removePendingNotificationRequests(withIdentifiers: ids)
        refreshPending()
    }

    func cancelMatching(prefix: String) {
        center.getPendingNotificationRequests { reqs in
            let ids = reqs.map { $0.identifier }.filter { $0.hasPrefix(prefix) }
            self.center.removePendingNotificationRequests(withIdentifiers: ids)
            DispatchQueue.main.async { self.refreshPending() }
        }
    }

    func cancelAll() {
        center.removeAllPendingNotificationRequests()
        refreshPending()
    }

    private func at9am(_ date: Date) -> Date {
        let cal = Calendar.current
        let start = cal.startOfDay(for: date)
        return cal.date(byAdding: .hour, value: 9, to: start) ?? date
    }

    // MARK: Domain scheduling for a batch

    /// (Re)schedules every reminder for a batch. Cancels the batch's old ones first.
    func scheduleBatch(_ batch: Batch, enabled: Bool) {
        cancelBatch(batch.id)
        guard enabled else { return }

        let status = IncubationEngine.status(for: batch)
        let prefix = "batch-\(batch.id.uuidString)"

        // Candling days
        for day in batch.candlingDays.sorted() {
            let date = at9am(batch.setDate.adding(days: day))
            schedule(id: "\(prefix)-candle-\(day)",
                     title: "Candle day \(day) — \(batch.name)",
                     body: "Time to candle your \(batch.species.label.lowercased()) eggs and check development.",
                     date: date)
        }

        // Lockdown (stop turning)
        let lockdownDate = at9am(batch.setDate.adding(days: batch.species.lockdownDay))
        schedule(id: "\(prefix)-lockdown",
                 title: "Lockdown — \(batch.name)",
                 body: "Day \(batch.species.lockdownDay): stop turning, raise humidity, and don't open the incubator.",
                 date: lockdownDate)

        // Expected hatch
        schedule(id: "\(prefix)-hatch",
                 title: "Hatch day — \(batch.name)",
                 body: "Day \(batch.species.incubationDays): your eggs are due to hatch. Watch for pips!",
                 date: at9am(status.hatchDate))

        // Brooder handoff (2 days after hatch)
        schedule(id: "\(prefix)-brooder",
                 title: "Move chicks to brooder — \(batch.name)",
                 body: "Chicks should be dry and fluffy now — set up warmth and water in the brooder.",
                 date: at9am(status.hatchDate.adding(days: 2)))
    }

    func cancelBatch(_ batchId: UUID) {
        cancelMatching(prefix: "batch-\(batchId.uuidString)")
    }
}
