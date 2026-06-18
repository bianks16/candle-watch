//
//  AppData.swift
//  CandleWatch
//
//  The app's domain store. @Published arrays persist to JSON on didSet.
//  Holds all domain actions (add/edit/delete + cascades to history & alerts).
//

import SwiftUI

final class AppData: ObservableObject {

    @Published var batches: [Batch] = []                  { didSet { Persistence.save(batches, to: "batches") } }
    @Published var sessions: [CandleSession] = []         { didSet { Persistence.save(sessions, to: "sessions") } }
    @Published var airCells: [AirCellMeasurement] = []    { didSet { Persistence.save(airCells, to: "airCells") } }
    @Published var conditions: [ConditionLog] = []        { didSet { Persistence.save(conditions, to: "conditions") } }
    @Published var turnings: [TurningLog] = []            { didSet { Persistence.save(turnings, to: "turnings") } }
    @Published var hatchEvents: [HatchEvent] = []         { didSet { Persistence.save(hatchEvents, to: "hatchEvents") } }
    @Published var handoffs: [BrooderHandoff] = []        { didSet { Persistence.save(handoffs, to: "handoffs") } }
    @Published var photos: [MarkerPhoto] = []             { didSet { Persistence.save(photos, to: "photos") } }
    @Published var history: [HistoryEvent] = []           { didSet { Persistence.save(history, to: "history") } }

    init() { load() }

    private func load() {
        batches = Persistence.load([Batch].self, from: "batches") ?? []
        sessions = Persistence.load([CandleSession].self, from: "sessions") ?? []
        airCells = Persistence.load([AirCellMeasurement].self, from: "airCells") ?? []
        conditions = Persistence.load([ConditionLog].self, from: "conditions") ?? []
        turnings = Persistence.load([TurningLog].self, from: "turnings") ?? []
        hatchEvents = Persistence.load([HatchEvent].self, from: "hatchEvents") ?? []
        handoffs = Persistence.load([BrooderHandoff].self, from: "handoffs") ?? []
        photos = Persistence.load([MarkerPhoto].self, from: "photos") ?? []
        history = Persistence.load([HistoryEvent].self, from: "history") ?? []
    }

    // MARK: - Lookups

    var activeBatches: [Batch] {
        batches.filter { !$0.archived }
            .sorted { IncubationEngine.status(for: $0).daysToHatch < IncubationEngine.status(for: $1).daysToHatch }
    }

    func batch(_ id: UUID?) -> Batch? { batches.first { $0.id == id } }
    func batchIndex(_ id: UUID) -> Int? { batches.firstIndex { $0.id == id } }

    func sessions(for batchId: UUID) -> [CandleSession] {
        sessions.filter { $0.batchId == batchId }.sorted { $0.day < $1.day }
    }
    func airCells(for batchId: UUID) -> [AirCellMeasurement] {
        airCells.filter { $0.batchId == batchId }.sorted { $0.day < $1.day }
    }
    func conditions(for batchId: UUID) -> [ConditionLog] {
        conditions.filter { $0.batchId == batchId }.sorted { $0.date > $1.date }
    }
    func turnings(for batchId: UUID) -> [TurningLog] {
        turnings.filter { $0.batchId == batchId }.sorted { $0.date > $1.date }
    }
    func hatchEvents(for batchId: UUID) -> [HatchEvent] {
        hatchEvents.filter { $0.batchId == batchId }.sorted { $0.date < $1.date }
    }
    func handoffs(for batchId: UUID) -> [BrooderHandoff] {
        handoffs.filter { $0.batchId == batchId }.sorted { $0.date > $1.date }
    }
    func photos(for batchId: UUID) -> [MarkerPhoto] {
        photos.filter { $0.batchId == batchId }.sorted { $0.date > $1.date }
    }
    func history(for batchId: UUID) -> [HistoryEvent] {
        history.filter { $0.batchId == batchId }.sorted { $0.date > $1.date }
    }

    func hatchedCount(for batchId: UUID) -> Int {
        hatchEvents.filter { $0.batchId == batchId }.reduce(0) { $0 + $1.count }
    }

    // MARK: - History helper

    private func log(_ kind: HistoryEvent.Kind, title: String, detail: String, batchId: UUID?) {
        history.insert(HistoryEvent(kind: kind, date: Date(), title: title, detail: detail, batchId: batchId), at: 0)
    }

    // MARK: - Batch actions

    func addBatch(_ batch: Batch, settings: AppSettings, notifications: NotificationManager) {
        batches.append(batch)
        log(.set, title: "Set \(batch.name)",
            detail: "\(batch.eggCount) \(batch.species.label.lowercased()) eggs",
            batchId: batch.id)
        notifications.scheduleBatch(batch, enabled: settings.notificationsEnabled)
    }

    func updateBatch(_ batch: Batch, settings: AppSettings, notifications: NotificationManager) {
        guard let idx = batchIndex(batch.id) else { return }
        batches[idx] = batch
        notifications.scheduleBatch(batch, enabled: settings.notificationsEnabled)
    }

    func deleteBatch(_ batch: Batch, notifications: NotificationManager) {
        notifications.cancelBatch(batch.id)
        sessions.removeAll { $0.batchId == batch.id }
        airCells.removeAll { $0.batchId == batch.id }
        conditions.removeAll { $0.batchId == batch.id }
        turnings.removeAll { $0.batchId == batch.id }
        hatchEvents.removeAll { $0.batchId == batch.id }
        handoffs.removeAll { $0.batchId == batch.id }
        for p in photos where p.batchId == batch.id { Persistence.deletePhoto(p.file) }
        photos.removeAll { $0.batchId == batch.id }
        batches.removeAll { $0.id == batch.id }
    }

    func setArchived(_ batch: Batch, archived: Bool, notifications: NotificationManager) {
        guard let idx = batchIndex(batch.id) else { return }
        batches[idx].archived = archived
        if archived { notifications.cancelBatch(batch.id) }
    }

    // MARK: - Egg classification

    func setEggClassification(batchId: UUID, eggId: UUID, to value: EggClassification) {
        guard let bIdx = batchIndex(batchId),
              let eIdx = batches[bIdx].eggs.firstIndex(where: { $0.id == eggId }) else { return }
        batches[bIdx].eggs[eIdx].classification = value
        if value != .clear && value != .quitter {
            batches[bIdx].eggs[eIdx].culled = false
        }
    }

    func setEggCulled(batchId: UUID, eggId: UUID, culled: Bool) {
        guard let bIdx = batchIndex(batchId),
              let eIdx = batches[bIdx].eggs.firstIndex(where: { $0.id == eggId }) else { return }
        batches[bIdx].eggs[eIdx].culled = culled
        if culled {
            let egg = batches[bIdx].eggs[eIdx]
            log(.cleared, title: "Removed \(egg.displayName)",
                detail: "\(egg.classification.label) culled from \(batches[bIdx].name)",
                batchId: batchId)
        }
    }

    func setEggHatched(batchId: UUID, eggId: UUID, hatched: Bool) {
        guard let bIdx = batchIndex(batchId),
              let eIdx = batches[bIdx].eggs.firstIndex(where: { $0.id == eggId }) else { return }
        batches[bIdx].eggs[eIdx].hatched = hatched
    }

    // MARK: - Candle session

    func saveCandleSession(batchId: UUID, day: Int, results: [UUID: EggClassification], note: String) {
        // Apply latest classification to the eggs.
        if let bIdx = batchIndex(batchId) {
            for (eggId, cls) in results {
                if let eIdx = batches[bIdx].eggs.firstIndex(where: { $0.id == eggId }) {
                    batches[bIdx].eggs[eIdx].classification = cls
                }
            }
        }
        // Replace an existing session for the same day, or add a new one.
        var session = CandleSession(batchId: batchId, day: day, date: Date(), note: note, results: results)
        if let existing = sessions.firstIndex(where: { $0.batchId == batchId && $0.day == day }) {
            session.id = sessions[existing].id
            sessions[existing] = session
        } else {
            sessions.append(session)
        }
        let name = batch(batchId)?.name ?? "batch"
        log(.candled, title: "Candled day \(day)",
            detail: "\(name): \(session.developingCount) developing · \(session.clearCount) clear · \(session.quitterCount) quitter",
            batchId: batchId)
    }

    // MARK: - Air cell

    func addAirCell(_ m: AirCellMeasurement) {
        if let idx = airCells.firstIndex(where: { $0.batchId == m.batchId && $0.day == m.day }) {
            airCells[idx] = m
        } else {
            airCells.append(m)
        }
    }
    func deleteAirCell(_ m: AirCellMeasurement) {
        if let f = m.photoFile { Persistence.deletePhoto(f) }
        airCells.removeAll { $0.id == m.id }
    }

    // MARK: - Conditions / Turning

    func addCondition(_ c: ConditionLog) { conditions.append(c) }
    func deleteCondition(_ c: ConditionLog) { conditions.removeAll { $0.id == c.id } }

    func addTurning(_ t: TurningLog) { turnings.append(t) }
    func deleteTurning(_ t: TurningLog) { turnings.removeAll { $0.id == t.id } }

    // MARK: - Hatch / handoff

    func addHatchEvent(_ e: HatchEvent) {
        hatchEvents.append(e)
        let name = batch(e.batchId)?.name ?? "batch"
        log(.hatched, title: "\(e.count) hatched",
            detail: "\(name): day \(e.day)\(e.assisted ? " (assisted)" : "")",
            batchId: e.batchId)
    }
    func deleteHatchEvent(_ e: HatchEvent) { hatchEvents.removeAll { $0.id == e.id } }

    func addHandoff(_ h: BrooderHandoff) {
        handoffs.append(h)
        let name = batch(h.batchId)?.name ?? "batch"
        log(.handoff, title: "Moved to brooder",
            detail: "\(name): \(h.chickCount) chicks",
            batchId: h.batchId)
    }
    func deleteHandoff(_ h: BrooderHandoff) { handoffs.removeAll { $0.id == h.id } }

    // MARK: - Photos

    func addPhoto(_ p: MarkerPhoto) { photos.append(p) }
    func deletePhoto(_ p: MarkerPhoto) {
        Persistence.deletePhoto(p.file)
        photos.removeAll { $0.id == p.id }
    }

    func lockdownLogged(for batchId: UUID) -> Bool {
        history.contains { $0.batchId == batchId && $0.kind == .lockdown }
    }
    func confirmLockdown(batchId: UUID) {
        guard !lockdownLogged(for: batchId) else { return }
        let name = batch(batchId)?.name ?? "batch"
        log(.lockdown, title: "Lockdown started", detail: "\(name): turning stopped, humidity raised", batchId: batchId)
    }

    // MARK: - Backup / reset

    func exportBackup() -> URL? {
        let backup = Backup(
            batches: batches, sessions: sessions, airCells: airCells,
            conditions: conditions, turnings: turnings, hatchEvents: hatchEvents,
            handoffs: handoffs, photos: photos, history: history)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted]
        encoder.dateEncodingStrategy = .iso8601
        guard let data = try? encoder.encode(backup) else { return nil }
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("CandleWatch-Backup.json")
        try? data.write(to: url, options: .atomic)
        return url
    }

    func eraseAll(notifications: NotificationManager) {
        notifications.cancelAll()
        for p in photos { Persistence.deletePhoto(p.file) }
        batches = []; sessions = []; airCells = []; conditions = []
        turnings = []; hatchEvents = []; handoffs = []; photos = []; history = []
    }

    struct Backup: Codable {
        var batches: [Batch]
        var sessions: [CandleSession]
        var airCells: [AirCellMeasurement]
        var conditions: [ConditionLog]
        var turnings: [TurningLog]
        var hatchEvents: [HatchEvent]
        var handoffs: [BrooderHandoff]
        var photos: [MarkerPhoto]
        var history: [HistoryEvent]
    }
}
