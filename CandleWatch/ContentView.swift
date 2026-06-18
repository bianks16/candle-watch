//
//  ContentView.swift
//  CandleWatch
//
//  RootView — the flow coordinator. Splash → Onboarding → Main, with the
//  user-selected theme applied app-wide and the matching palette injected.
//

import SwiftUI

struct RootView: View {
    @EnvironmentObject private var settings: AppSettings
    @Environment(\.colorScheme) private var systemScheme

    @State private var showSplash = true

    private var resolvedScheme: ColorScheme {
        settings.theme.colorScheme ?? systemScheme
    }

    var body: some View {
        ZStack {
            if showSplash {
                SplashView(isActive: $showSplash)
                    .transition(.opacity)
            } else if !settings.hasCompletedOnboarding {
                OnboardingView()
                    .transition(.opacity)
            } else {
                MainTabView()
                    .transition(.opacity)
            }
        }
        .preferredColorScheme(settings.theme.colorScheme)
        .paletteFor(resolvedScheme)
    }
}
