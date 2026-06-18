//
//  Engines.swift
//  CandleWatch
//
//  Pure business logic. No SwiftUI state, fully testable functions:
//   • IncubationEngine     — countdown, lockdown, next candling, progress
//   • CandlingGuide        — "what to look for" per checkpoint day
//   • AirCellEngine        — expected vs actual air-cell size & humidity advice
//   • HatchResultsEngine   — fertility %, hatch % of set / of fertile
//
//  Disclaimer: timings are indicative; exact dates depend on species & setup.
//

import Foundation

// MARK: - Incubation status

struct IncubationStatus {
    let currentDay: Int
    let totalDays: Int
    let lockdownDay: Int
    let setDate: Date
    let hatchDate: Date
    let lockdownDate: Date
    let daysToHatch: Int
    let daysToLockdown: Int
    let nextCandlingDay: Int?
    let nextCandlingDate: Date?
    let progress: Double      // 0…1
    let isInLockdown: Bool
    let isHatched: Bool       // past expected hatch day

    var phaseLabel: String {
        if isHatched { return "Hatch window" }
        if isInLockdown { return "Lockdown" }
        if currentDay <= 0 { return "Just set" }
        return "Incubating"
    }

    /// "Day N of M" with safe clamping.
    var dayLabel: String {
        let d = max(0, min(currentDay, totalDays))
        return "Day \(d) of \(totalDays)"
    }
}

enum IncubationEngine {
    /// Builds the live status for a batch relative to `now`.
    static func status(for batch: Batch, now: Date = Date()) -> IncubationStatus {
        let total = batch.species.incubationDays
        let lockdown = batch.species.lockdownDay
        let setStart = batch.setDate.startOfDay
        let current = setStart.days(to: now.startOfDay)
        let hatchDate = setStart.adding(days: total)
        let lockdownDate = setStart.adding(days: lockdown)

        // Next candling checkpoint that hasn't passed yet.
        let upcoming = batch.candlingDays.sorted().first { $0 >= current }
        let nextDate = upcoming.map { setStart.adding(days: $0) }

        let progress = total > 0 ? min(1, max(0, Double(current) / Double(total))) : 0
        let inLockdown = current >= lockdown && current < total
        let hatched = current >= total

        return IncubationStatus(
            currentDay: current,
            totalDays: total,
            lockdownDay: lockdown,
            setDate: setStart,
            hatchDate: hatchDate,
            lockdownDate: lockdownDate,
            daysToHatch: max(0, total - current),
            daysToLockdown: max(0, lockdown - current),
            nextCandlingDay: upcoming,
            nextCandlingDate: nextDate,
            progress: progress,
            isInLockdown: inLockdown,
            isHatched: hatched
        )
    }
}

// MARK: - Candling guidance

struct CandlingGuidance {
    let day: Int
    let stageTitle: String
    let lookFor: [String]
    let developing: String
    let clear: String
    let quitter: String
    let difficultyNote: String
}

enum CandlingStage {
    case early, mid, late
}

enum CandlingGuide {
    /// Maps a candling day to a development stage by fraction of incubation.
    static func stage(forDay day: Int, species: Species) -> CandlingStage {
        let f = Double(day) / Double(max(1, species.incubationDays))
        if f < 0.45 { return .early }
        if f < 0.78 { return .mid }
        return .late
    }

    static func guidance(forDay day: Int, species: Species, eggColor: EggColor) -> CandlingGuidance {
        let s = stage(forDay: day, species: species)
        switch s {
        case .early:
            return CandlingGuidance(
                day: day,
                stageTitle: "Early — blood vessels appear",
                lookFor: [
                    "A spider-web of red blood vessels spreading from a dark spot.",
                    "A small dark dot (the embryo) near the centre.",
                    "Slow movement may be visible if you watch closely.",
                    "Veins should radiate evenly, not pool in one ring."
                ],
                developing: "Branching veins + a dark embryo spot = developing. Keep it.",
                clear: "Completely clear, bright, no veins = infertile (clear). Remove it.",
                quitter: "A red blood RING around the egg, or veins that have faded = early death (quitter). Remove it.",
                difficultyNote: eggColor.difficultyNote
            )
        case .mid:
            return CandlingGuidance(
                day: day,
                stageTitle: "Mid — dark mass & movement",
                lookFor: [
                    "A large dark mass filling much of the egg.",
                    "Clear movement when the egg is gently rotated.",
                    "A network of thick veins around the dark area.",
                    "A defined air cell at the wide (blunt) end."
                ],
                developing: "Big dark mass that moves, veins present = strong development. Keep it.",
                clear: "Still translucent and empty = infertile that you missed earlier. Remove it.",
                quitter: "Dark mass but NO movement, blood streaks, or a tide-line = died (quitter). Remove it.",
                difficultyNote: eggColor.difficultyNote
            )
        case .late:
            return CandlingGuidance(
                day: day,
                stageTitle: "Late — filled & air cell check",
                lookFor: [
                    "The egg is almost fully dark — chick fills the shell.",
                    "A large, well-defined air cell at the blunt end.",
                    "The air-cell boundary may dip down on one side (drawdown) before hatch.",
                    "Only a small bright area remains (the air cell)."
                ],
                developing: "Solid dark fill + a big air cell = ready. Move to lockdown, stop turning.",
                clear: "Bright and empty this late means it never developed. Remove it.",
                quitter: "Fully dark with a sharp tide-line and no movement = late death. Remove it before lockdown.",
                difficultyNote: eggColor.difficultyNote
            )
        }
    }
}

// MARK: - Air cell tracking

enum AirCellState {
    case tooSmall   // not losing enough moisture → too humid
    case onTrack
    case tooLarge   // losing too much moisture → too dry

    var label: String {
        switch self {
        case .tooSmall: return "Air cell small"
        case .onTrack:  return "On track"
        case .tooLarge: return "Air cell large"
        }
    }
    var advice: String {
        switch self {
        case .tooSmall: return "Air cell is smaller than ideal — eggs aren't losing enough water. Lower the humidity a few %."
        case .onTrack:  return "Air-cell growth looks right — keep humidity steady."
        case .tooLarge: return "Air cell is larger than ideal — eggs are drying too fast. Raise the humidity a few %."
        }
    }
}

struct AirCellAssessment {
    let day: Int
    let expectedPercent: Double
    let actualPercent: Double
    let state: AirCellState
}

enum AirCellEngine {
    /// Indicative target air-cell size (% of egg) for a given day & species.
    /// Grows from a few % early to roughly a third of the egg by hatch.
    static func expectedPercent(day: Int, species: Species) -> Double {
        let f = min(1, max(0, Double(day) / Double(max(1, species.incubationDays))))
        // Eased curve: ~5% near the start → ~33% at hatch.
        let value = 5 + 28 * pow(f, 1.15)
        return min(34, value).rounded(1)
    }

    static func assess(day: Int, actualPercent: Double, species: Species, tolerance: Double = 3.5) -> AirCellAssessment {
        let expected = expectedPercent(day: day, species: species)
        let state: AirCellState
        if actualPercent < expected - tolerance { state = .tooSmall }
        else if actualPercent > expected + tolerance { state = .tooLarge }
        else { state = .onTrack }
        return AirCellAssessment(day: day, expectedPercent: expected, actualPercent: actualPercent, state: state)
    }
}

// MARK: - Hatch results

struct HatchResults {
    let eggsSet: Int
    let clear: Int          // infertile
    let quitters: Int       // started then died (early)
    let fertile: Int
    let hatched: Int
    let deadInShell: Int    // fertile that didn't hatch and weren't logged as clear
    let fertilityPercent: Double
    let hatchOfSetPercent: Double
    let hatchOfFertilePercent: Double
    let suggestions: [String]
}

enum HatchResultsEngine {
    static func compute(batch: Batch, hatchedCount: Int) -> HatchResults {
        let set = max(0, batch.eggCount)
        let clear = batch.eggs.filter { $0.classification == .clear }.count
        let quitters = batch.eggs.filter { $0.classification == .quitter }.count
        let fertile = max(0, set - clear)
        let hatched = min(hatchedCount, fertile == 0 ? hatchedCount : fertile)
        let deadInShell = max(0, fertile - hatched)

        let fertilityPct = set > 0 ? Double(fertile) / Double(set) * 100 : 0
        let hatchSetPct = set > 0 ? Double(hatched) / Double(set) * 100 : 0
        let hatchFertilePct = fertile > 0 ? Double(hatched) / Double(fertile) * 100 : 0

        var tips: [String] = []
        if set > 0 {
            if fertilityPct < 70 {
                tips.append("Low fertility (\(fertilityPct.pct0)) points to the breeding flock — male/female ratio, age, or nutrition.")
            }
            if quitters > 0 && quitters >= Int(Double(fertile) * 0.15) {
                tips.append("Several early deaths — check that temperature was stable in the first week and eggs were turned.")
            }
            if deadInShell > 0 && hatchFertilePct < 75 && fertile > 0 {
                tips.append("Dead-in-shell suggests humidity or ventilation in the last days — review air-cell size and lockdown humidity.")
            }
            if hatchFertilePct >= 85 {
                tips.append("Great hatch of fertile eggs (\(hatchFertilePct.pct0)) — keep this setup as your baseline.")
            }
        }
        if tips.isEmpty { tips.append("Log clears, quitters and hatched chicks to get tailored suggestions.") }

        return HatchResults(
            eggsSet: set,
            clear: clear,
            quitters: quitters,
            fertile: fertile,
            hatched: hatched,
            deadInShell: deadInShell,
            fertilityPercent: fertilityPct.rounded(1),
            hatchOfSetPercent: hatchSetPct.rounded(1),
            hatchOfFertilePercent: hatchFertilePct.rounded(1),
            suggestions: tips
        )
    }
}
