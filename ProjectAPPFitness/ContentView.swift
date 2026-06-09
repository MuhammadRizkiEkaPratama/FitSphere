import SwiftUI

struct ContentView: View {
    @EnvironmentObject var profile: UserProfile
    @State private var selectedTab = 0

    var body: some View {
        if profile.hasCompletedOnboarding {
            TabView(selection: $selectedTab) {
                DashboardView(selectedTab: $selectedTab)
                    .tabItem { Label("Dashboard", systemImage: "house.fill") }
                    .tag(0)
                WorkoutView(selectedTab: $selectedTab)
                    .tabItem { Label("Workout", systemImage: "figure.strengthtraining.traditional") }
                    .tag(1)
                CameraView()
                    .tabItem { Label("Form Check", systemImage: "camera.fill") }
                    .tag(2)
                ProfileView()
                    .tabItem { Label("Profile", systemImage: "person.fill") }
                    .tag(3)
                CalendarView()
                    .tabItem { Label("Calendar", systemImage: "calendar") }
                    .tag(4)
            }
            .tint(.appAccent)
            .preferredColorScheme(.dark)
            .onReceive(NotificationCenter.default.publisher(
                for: NSNotification.Name("SwitchToTab")
            )) { notification in
                if let tab = notification.userInfo?["tab"] as? Int {
                    selectedTab = tab
                }
            }
        } else {
            OnboardingView()
                .preferredColorScheme(.dark)
        }
    }
}
