//
//  Models.swift
//  CandleWatch
//
//  All Codable domain models and enums for the candling / hatch tracker.
//

import SwiftUI

// MARK: - Species

enum Species: String, Codable, CaseIterable, Identifiable {
    case chicken, duck, quail, goose, turkey
    var id: String { rawValue }

    var label: String {
        switch self {
        case .chicken: return "Chicken"
        case .duck:    return "Duck"
        case .quail:   return "Quail"
        case .goose:   return "Goose"
        case .turkey:  return "Turkey"
        }
    }
    var emoji: String {
        switch self {
        case .chicken: return "🐔"
        case .duck:    return "🦆"
        case .quail:   return "🐤"
        case .goose:   return "🦢"
        case .turkey:  return "🦃"
        }
    }
    /// Total incubation length in days (set = day 0).
    var incubationDays: Int {
        switch self {
        case .chicken: return 21
        case .duck:    return 28
        case .quail:   return 18
        case .goose:   return 30
        case .turkey:  return 28
        }
    }
    /// Standard candling checkpoints.
    var defaultCandlingDays: [Int] {
        switch self {
        case .chicken: return [7, 14, 18]
        case .duck:    return [7, 14, 25]
        case .quail:   return [7, 14]
        case .goose:   return [8, 15, 27]
        case .turkey:  return [8, 14, 25]
        }
    }
    /// Lockdown day — stop turning, raise humidity.
    var lockdownDay: Int {
        switch self {
        case .chicken: return 18
        case .duck:    return 25
        case .quail:   return 15
        case .goose:   return 27
        case .turkey:  return 25
        }
    }
}

// MARK: - Egg shell color

enum EggColor: String, Codable, CaseIterable, Identifiable {
    case light, brown, dark
    var id: String { rawValue }
    var label: String {
        switch self {
        case .light: return "Light"
        case .brown: return "Brown"
        case .dark:  return "Dark"
        }
    }
    /// Candling difficulty note — darker shells transmit less light.
    var difficultyNote: String {
        switch self {
        case .light: return "Easy to candle — vessels and embryo show clearly."
        case .brown: return "Moderate — use a brighter lamp in full darkness."
        case .dark:  return "Hard to see through — strong lamp, dark room, candle the air-cell end."
        }
    }
    var difficulty: Int { // 1 easy … 3 hard
        switch self {
        case .light: return 1
        case .brown: return 2
        case .dark:  return 3
        }
    }
}

// MARK: - Egg classification

enum EggClassification: String, Codable, CaseIterable, Identifiable {
    case pending      // not yet candled
    case developing   // live embryo
    case clear        // infertile (never developed)
    case quitter      // started then died (early death / blood ring)
    var id: String { rawValue }
    var label: String {
        switch self {
        case .pending:    return "Pending"
        case .developing: return "Developing"
        case .clear:      return "Clear"
        case .quitter:    return "Quitter"
        }
    }
    var shortLabel: String {
        switch self {
        case .pending:    return "—"
        case .developing: return "Dev"
        case .clear:      return "Clear"
        case .quitter:    return "Quit"
        }
    }
    var icon: String {
        switch self {
        case .pending:    return "questionmark.circle"
        case .developing: return "heart.fill"
        case .clear:      return "circle.dashed"
        case .quitter:    return "xmark.octagon.fill"
        }
    }
    /// Eggs that should be culled (removed) from the incubator.
    var shouldCull: Bool { self == .clear || self == .quitter }
}

// MARK: - Incubation source

enum IncubationSource: String, Codable, CaseIterable, Identifiable {
    case incubator, broody
    var id: String { rawValue }
    var label: String { self == .incubator ? "Incubator" : "Broody hen" }
    var icon: String { self == .incubator ? "thermometer.medium" : "bird.fill" }
}

// MARK: - Batch

struct Batch: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var name: String
    var species: Species
    var setDate: Date
    var eggCount: Int
    var candlingDays: [Int]
    var eggColor: EggColor
    var source: IncubationSource
    var sourceName: String          // incubator model or hen name
    var marking: String             // e.g. pencil mark "X" / dates
    var notes: String

    // Live tracking
    var eggs: [EggRecord]
    var archived: Bool = false

    init(name: String,
         species: Species,
         setDate: Date,
         eggCount: Int,
         candlingDays: [Int]? = nil,
         eggColor: EggColor = .brown,
         source: IncubationSource = .incubator,
         sourceName: String = "",
         marking: String = "",
         notes: String = "") {
        self.name = name
        self.species = species
        self.setDate = setDate
        self.eggCount = eggCount
        self.candlingDays = candlingDays ?? species.defaultCandlingDays
        self.eggColor = eggColor
        self.source = source
        self.sourceName = sourceName
        self.marking = marking
        self.notes = notes
        self.eggs = (1...max(1, eggCount)).map { EggRecord(number: $0) }
    }
}

// MARK: - Egg record (one egg in a batch)

struct EggRecord: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var number: Int
    var label: String = ""
    var classification: EggClassification = .pending
    var culled: Bool = false
    var hatched: Bool = false
    var note: String = ""

    var displayName: String { label.isEmpty ? "Egg \(number)" : label }
}

// MARK: - Candle session

struct CandleSession: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var batchId: UUID
    var day: Int
    var date: Date
    var note: String = ""
    /// eggId -> classification recorded in this session
    var results: [UUID: EggClassification] = [:]

    var developingCount: Int { results.values.filter { $0 == .developing }.count }
    var clearCount: Int { results.values.filter { $0 == .clear }.count }
    var quitterCount: Int { results.values.filter { $0 == .quitter }.count }
}

// MARK: - Air cell measurement

struct AirCellMeasurement: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var batchId: UUID
    var day: Int
    var date: Date
    /// Air-cell size as a percentage of egg volume (0–100), estimated by the user.
    var sizePercent: Double
    var photoFile: String? = nil
    var note: String = ""
}

// MARK: - Incubator condition log

struct ConditionLog: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var batchId: UUID
    var date: Date
    var day: Int
    var temperature: Double   // stored in °C
    var humidity: Double      // % RH
    var note: String = ""
}

// MARK: - Turning log

struct TurningLog: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var batchId: UUID
    var date: Date
    var auto: Bool            // automatic turner vs manual
    var timesPerDay: Int
    var note: String = ""
}

// MARK: - Hatch event (chick out of shell)

struct HatchEvent: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var batchId: UUID
    var date: Date
    var day: Int
    var count: Int           // chicks hatched in this entry
    var assisted: Bool = false
    var note: String = ""
}

// MARK: - Brooder handoff

struct BrooderHandoff: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var batchId: UUID
    var date: Date
    var chickCount: Int
    var brooderTemp: Double   // °C
    var careNotes: String = ""
}

// MARK: - Marker photo

struct MarkerPhoto: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var batchId: UUID
    var day: Int
    var date: Date
    var file: String
    var caption: String = ""
    var isChick: Bool = false  // hatched-chick photo vs candling photo
}

// MARK: - History event

struct HistoryEvent: Identifiable, Codable, Hashable {
    enum Kind: String, Codable {
        case set, candled, cleared, lockdown, hatched, handoff
        var icon: String {
            switch self {
            case .set:      return "tray.and.arrow.down.fill"
            case .candled:  return "flashlight.on.fill"
            case .cleared:  return "trash.fill"
            case .lockdown: return "lock.fill"
            case .hatched:  return "bird.fill"
            case .handoff:  return "arrow.right.circle.fill"
            }
        }
    }
    var id: UUID = UUID()
    var kind: Kind
    var date: Date
    var title: String
    var detail: String
    var batchId: UUID?
}
