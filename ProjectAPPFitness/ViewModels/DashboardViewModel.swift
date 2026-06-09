import SwiftUI
import Combine

class DashboardViewModel: ObservableObject {
    @Published var healthKit        = HealthKitService()
    @Published var isLoading        = false
    @Published var errorMessage:      String? = nil
    @Published var todayHeartRate:    Double   = 0
    @Published var todaySleepHours:   Double   = 0

    @Published private var userCalorieGoal: Int = 2000
    private var cancellables = Set<AnyCancellable>()

    init() {
        healthKit.objectWillChange
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in self?.objectWillChange.send() }
            .store(in: &cancellables)
    }

    var calorieProgress: Double {
        let goal = max(userCalorieGoal, 1)
        return min(healthKit.todayActiveEnergy / Double(goal), 1.0)
    }

    var greetingText: String {
        let hour = Calendar.current.component(.hour, from: Date())
        if hour < 12 { return "Good morning" }
        if hour < 17 { return "Good afternoon" }
        return "Good evening"
    }

    var progressColor: Color {
        let p = calorieProgress
        if p >= 1.0 { return Color(hex: "#10B981") }
        if p >= 0.9 { return Color(hex: "#F59E0B") }
        return .appAccent
    }

    func loadData(calGoal: Int) async {
        await MainActor.run {
            userCalorieGoal = calGoal
            isLoading = true
            errorMessage = nil
        }
        do {
            try await healthKit.requestAuthorization()
            await healthKit.fetchTodayStats()
            healthKit.startObserving()
            let hr    = await healthKit.fetchHeartRate()
            let sleep = await healthKit.fetchSleepHours()
            await MainActor.run {
                todayHeartRate  = hr
                todaySleepHours = sleep
            }
        } catch {
            await MainActor.run {
                errorMessage = "Health data unavailable. Enable HealthKit in Settings."
            }
        }
        await MainActor.run { isLoading = false }
    }
}
