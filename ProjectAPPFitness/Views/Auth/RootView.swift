import SwiftUI

struct RootView: View {
    @EnvironmentObject var authService: AuthService
    @EnvironmentObject var profile: UserProfile
    @EnvironmentObject var sessionStore: SessionStore
    @EnvironmentObject var scheduleStore: WorkoutScheduleStore
    @EnvironmentObject var catalogService: ExerciseCatalogService

    var body: some View {
        Group {
            if !authService.isAuthenticated {
                AuthView()
            } else if !profile.hasCompletedOnboarding {
                OnboardingView()
            } else {
                ContentView()
            }
        }
        .animation(.easeInOut(duration: 0.35), value: authService.isAuthenticated)
        .animation(.easeInOut(duration: 0.35), value: profile.hasCompletedOnboarding)
    }
}
