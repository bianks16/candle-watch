//
//  CandleWatchApp.swift
//  CandleWatch
//
//  App entry point. Injects the three shared stores and routes through
//  Splash → Onboarding (first launch only) → Main.
//

import SwiftUI

@main
struct CandleWatchApp: App {
    @StateObject private var data = AppData()
    @StateObject private var settings = AppSettings()
    @StateObject private var notifications = NotificationManager()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(data)
                .environmentObject(settings)
                .environmentObject(notifications)
        }
    }
}
