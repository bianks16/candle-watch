//
//  Extensions.swift
//  CandleWatch
//
//  Small date / formatting / numeric utilities used across the app.
//

import SwiftUI

extension Date {
    var startOfDay: Date { Calendar.current.startOfDay(for: self) }

    func adding(days: Int) -> Date {
        Calendar.current.date(byAdding: .day, value: days, to: self) ?? self
    }

    /// Whole calendar days from `self` to `other` (positive if other is later).
    func days(to other: Date) -> Int {
        let a = Calendar.current.startOfDay(for: self)
        let b = Calendar.current.startOfDay(for: other)
        return Calendar.current.dateComponents([.day], from: a, to: b).day ?? 0
    }

    var mediumString: String {
        let f = DateFormatter()
        f.dateStyle = .medium
        f.timeStyle = .none
        return f.string(from: self)
    }

    var shortString: String {
        let f = DateFormatter()
        f.dateFormat = "d MMM"
        return f.string(from: self)
    }

    var dayMonthYear: String {
        let f = DateFormatter()
        f.dateFormat = "d MMM yyyy"
        return f.string(from: self)
    }

    var weekdayShort: String {
        let f = DateFormatter()
        f.dateFormat = "EEE"
        return f.string(from: self)
    }
}

extension Double {
    /// Rounds to `places` decimal places.
    func rounded(_ places: Int) -> Double {
        let p = pow(10.0, Double(places))
        return (self * p).rounded() / p
    }
    var pct0: String { "\(Int(self.rounded()))%" }
    var oneDecimal: String { String(format: "%.1f", self) }
}

// MARK: - Temperature units

enum TempUnit: String, CaseIterable, Identifiable {
    case celsius, fahrenheit
    var id: String { rawValue }
    var label: String { self == .celsius ? "°C" : "°F" }
    var symbol: String { self == .celsius ? "°C" : "°F" }

    /// Convert a stored Celsius value to the display unit.
    func fromCelsius(_ c: Double) -> Double {
        self == .celsius ? c : c * 9 / 5 + 32
    }
    /// Convert a display-unit value back to stored Celsius.
    func toCelsius(_ v: Double) -> Double {
        self == .celsius ? v : (v - 32) * 5 / 9
    }
}

// MARK: - View helpers

extension View {
    /// Conditionally apply a transform.
    @ViewBuilder
    func ifLet<T, Content: View>(_ value: T?, transform: (Self, T) -> Content) -> some View {
        if let value = value { transform(self, value) } else { self }
    }

    /// Hides the keyboard from anywhere.
    func dismissKeyboard() {
        UIApplication.shared.sendAction(
            #selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
    }
}
