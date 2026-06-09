import SwiftUI
import FirebaseCore
import GoogleSignIn

@main
struct ProjectAPPFitnessApp: App {
    @StateObject private var authService    = AuthService()
    @StateObject private var profile        = UserProfile()
    @StateObject private var sessionStore   = SessionStore()
    @StateObject private var scheduleStore  = WorkoutScheduleStore()
    @StateObject private var catalogService = ExerciseCatalogService.shared

    init() {
        FirebaseApp.configure()
        Self.removeLegacyDummyData()
        configureTabBarAppearance()
    }

    private static func removeLegacyDummyData() {
        let ud = UserDefaults.standard
        guard ud.bool(forKey: "fitsphere_dummy_seeded_v2") else { return }
        [
            "fitsphere_dummy_seeded_v2",
            "fitsphere_sessions",
            "fitsphere_schedule",
            "fitsphere_cached_plan",
            "fitsphere_name",
            "fitsphere_gender",
            "fitsphere_age",
            "fitsphere_weightKg",
            "fitsphere_heightCm",
            "fitsphere_targetWeightKg",
            "fitsphere_dailyCalorieGoal",
            "fitsphere_fitnessGoal",
            "fitsphere_fitnessLevel",
            "fitsphere_activityLevel",
            "fitsphere_workoutsPerWeek",
            "fitsphere_preferredWorkoutTime",
            "fitsphere_hasCompletedOnboarding"
        ].forEach { ud.removeObject(forKey: $0) }
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(authService)
                .environmentObject(profile)
                .environmentObject(sessionStore)
                .environmentObject(scheduleStore)
                .environmentObject(catalogService)
                .onAppear {
                    sessionStore.load()
                    authService.userProfile   = profile
                    authService.sessionStore  = sessionStore
                    authService.scheduleStore = scheduleStore
                    Task {
                        let granted = await NotificationService.shared.requestPermission()
                        if granted {
                            NotificationService.shared.scheduleDailyRecommendationNotifications()
                        }
                    }
                }
                .task { await ExerciseCatalogService.shared.fetchIfNeeded() }
                .onOpenURL { url in
                    GIDSignIn.sharedInstance.handle(url)
                }
        }
    }

    private func configureTabBarAppearance() {
        let appearance = UITabBarAppearance()
        appearance.configureWithOpaqueBackground()
        appearance.backgroundColor = UIColor(Color.appBackground)
        UITabBar.appearance().standardAppearance = appearance
        UITabBar.appearance().scrollEdgeAppearance = appearance
    }
}
