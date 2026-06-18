//
//  AppSettings.swift
//  CandleWatch
//
//  UserDefaults-backed app preferences. Computed properties with a manual
//  objectWillChange.send() so SwiftUI rebuilds on every change (the reliable
//  pattern — @AppStorage inside an ObservableObject does not publish).
//

import SwiftUI

final class AppSettings: ObservableObject {
    private let d = UserDefaults.standard

    private func str(_ key: String, _ fallback: String) -> String { d.string(forKey: key) ?? fallback }
    private func int(_ key: String, _ fallback: Int) -> Int { d.object(forKey: key) == nil ? fallback : d.integer(forKey: key) }
    private func dbl(_ key: String, _ fallback: Double) -> Double { d.object(forKey: key) == nil ? fallback : d.double(forKey: key) }
    private func bool(_ key: String, _ fallback: Bool) -> Bool { d.object(forKey: key) == nil ? fallback : d.bool(forKey: key) }
    private func date(_ key: String, _ fallback: Date) -> Date { (d.object(forKey: key) as? Date) ?? fallback }
    private func put<T>(_ value: T, _ key: String) {
        objectWillChange.send()
        d.set(value, forKey: key)
    }

    // MARK: Onboarding gate
    var hasCompletedOnboarding: Bool {
        get { bool("hasCompletedOnboarding", false) }
        set { put(newValue, "hasCompletedOnboarding") }
    }

    // MARK: Theme
    var theme: AppTheme {
        get { AppTheme(rawValue: str("appTheme", AppTheme.dark.rawValue)) ?? .dark }
        set { put(newValue.rawValue, "appTheme") }
    }

    // MARK: Defaults chosen during onboarding
    var defaultSpecies: Species {
        get { Species(rawValue: str("defaultSpecies", Species.chicken.rawValue)) ?? .chicken }
        set { put(newValue.rawValue, "defaultSpecies") }
    }

    var defaultEggColor: EggColor {
        get { EggColor(rawValue: str("defaultEggColor", EggColor.brown.rawValue)) ?? .brown }
        set { put(newValue.rawValue, "defaultEggColor") }
    }

    /// Candling days stored as a CSV string, e.g. "7,14,18".
    var defaultCandlingDays: [Int] {
        get {
            let raw = str("defaultCandlingDays", "")
            if raw.isEmpty { return defaultSpecies.defaultCandlingDays }
            return raw.split(separator: ",").compactMap { Int($0.trimmingCharacters(in: .whitespaces)) }
        }
        set { put(newValue.map(String.init).joined(separator: ","), "defaultCandlingDays") }
    }

    // MARK: Onboarding scratch (used to seed the first batch)
    var onboardSetDate: Date {
        get { date("onboardSetDate", Date()) }
        set { put(newValue, "onboardSetDate") }
    }
    var onboardEggCount: Int {
        get { int("onboardEggCount", 12) }
        set { put(newValue, "onboardEggCount") }
    }

    // MARK: Behaviour toggles
    var notificationsEnabled: Bool {
        get { bool("notificationsEnabled", true) }
        set { put(newValue, "notificationsEnabled") }
    }
    var conditionsLoggingEnabled: Bool {
        get { bool("conditionsLoggingEnabled", true) }
        set { put(newValue, "conditionsLoggingEnabled") }
    }

    // MARK: Units
    var tempUnit: TempUnit {
        get { TempUnit(rawValue: str("tempUnit", TempUnit.celsius.rawValue)) ?? .celsius }
        set { put(newValue.rawValue, "tempUnit") }
    }

    func resetOnboarding() { hasCompletedOnboarding = false }
}
