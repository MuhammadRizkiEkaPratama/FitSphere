import SwiftUI

@MainActor
class WorkoutViewModel: ObservableObject {

    struct ChatMessage: Identifiable {
        let id        = UUID()
        let role:      String
        let content:   String
        let timestamp: Date
    }

    static let shared = WorkoutViewModel()

    @Published var workoutPlan:   WorkoutPlan?  = nil
    @Published var isLoading:     Bool          = false
    @Published var errorMessage:  String?       = nil
    @Published var chatMessages:  [ChatMessage] = []
    @Published var userInput:     String        = ""
    @Published var isChatLoading: Bool          = false

    var workoutExerciseNames: [String] {
        workoutPlan?.exercises.map { $0.name.lowercased() } ?? []
    }

    var onProfileUpdate: ((String, String) -> Void)? = nil
    var onRegeneratePlan: (() -> Void)? = nil
    var onAddNote: ((String, String) -> Void)? = nil

    private let groq       = GroqService()
    private let healthKit  = HealthKitService()
    private let planCacheKey = "fitsphere_cached_plan"

    func fetchWorkout(profile: UserProfile, caloriesBurned: Double = 0) async {
        isLoading    = true
        errorMessage = nil
        // Fetch real HealthKit calories; fall back to the passed value if unavailable
        let realCalories = await healthKit.fetchActiveEnergy()
        let calories = realCalories > 0 ? realCalories : caloriesBurned
        do {
            let plan = try await groq.getWorkoutRecommendation(
                name:             profile.name,
                age:              profile.age,
                weightKg:         profile.weightKg,
                fitnessGoal:      profile.fitnessGoal,
                fitnessLevel:     profile.fitnessLevel,
                caloriesBurned:   calories,
                dailyCalorieGoal: profile.dailyCalorieGoal
            )
            workoutPlan = plan
            isLoading   = false
            if let data = try? JSONEncoder().encode(plan) {
                UserDefaults.standard.set(data, forKey: planCacheKey)
            }
        } catch {
            errorMessage = error.localizedDescription
            isLoading    = false
        }
    }

    func removeExercise(id: UUID) {
        workoutPlan?.exercises.removeAll { $0.id == id }
        cachePlan()
    }

    func replaceExercise(id: UUID, withName: String) {
        guard let idx = workoutPlan?.exercises.firstIndex(where: { $0.id == id }) else { return }
        let old = workoutPlan!.exercises[idx]
        let cat = ExerciseCatalogService.shared.exercises.first { $0.name.lowercased() == withName.lowercased() }
        let repsInt = cat.flatMap { Int($0.reps) } ?? old.reps
        let replacement = WorkoutExercise(
            name:         withName,
            sets:         cat?.sets         ?? old.sets,
            reps:         repsInt,
            restSeconds:  cat?.restSeconds  ?? old.restSeconds,
            notes:        nil,
            instructions: cat?.instructions ?? old.instructions
        )
        workoutPlan?.exercises[idx] = replacement
        cachePlan()
    }

    private func cachePlan() {
        guard let plan = workoutPlan,
              let data = try? JSONEncoder().encode(plan) else { return }
        UserDefaults.standard.set(data, forKey: planCacheKey)
    }

    func loadCachedPlan() {
        guard
            let data = UserDefaults.standard.data(forKey: planCacheKey),
            let plan = try? JSONDecoder().decode(WorkoutPlan.self, from: data)
        else { return }
        if let first = plan.exercises.first, first.instructions.isEmpty {
            UserDefaults.standard.removeObject(forKey: planCacheKey)
            return
        }
        workoutPlan = plan
    }

    func sendChatMessage(profile: UserProfile) async {
        let text = userInput.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }

        chatMessages.append(ChatMessage(role: "user", content: text, timestamp: Date.now))
        userInput     = ""
        isChatLoading = true

        do {
            let response = try await groq.getCoachMessageWithActions(
                userMessage: text,
                workoutPlan: workoutPlan,
                profile: profile
            )
            chatMessages.append(ChatMessage(role: "assistant", content: response.message, timestamp: Date.now))
            for action in response.actions ?? [] {
                applyAction(action, profile: profile)
            }
            isChatLoading = false
        } catch {
            chatMessages.append(ChatMessage(
                role: "assistant",
                content: "Sorry, I had trouble connecting. Please try again.",
                timestamp: Date.now
            ))
            isChatLoading = false
        }
    }

    private func applyAction(_ action: CoachAction, profile: UserProfile) {
        switch action.type {
        case "update_profile":
            guard let field = action.field, let value = action.value else { return }
            onProfileUpdate?(field, value)
            let desc: String
            switch field {
            case "fitnessGoal":      desc = "Fitness goal updated to \(value.replacing("_", with: " "))"
            case "fitnessLevel":     desc = "Fitness level updated to \(value)"
            case "dailyCalorieGoal": desc = "Daily calorie goal updated to \(value) kcal"
            case "weightKg":         desc = "Weight updated to \(value) kg"
            case "heightCm":         desc = "Height updated to \(value) cm"
            case "age":              desc = "Age updated to \(value)"
            case "name":             desc = "Name updated to \(value)"
            default:                 desc = "Profile updated"
            }
            chatMessages.append(ChatMessage(role: "system", content: "✓ \(desc)", timestamp: Date.now))
        case "regenerate_plan":
            onRegeneratePlan?()
            chatMessages.append(ChatMessage(role: "system", content: "✓ Generating new workout plan…", timestamp: Date.now))
        case "add_note":
            guard let field = action.field, let note = action.note else { return }
            onAddNote?(field, note)
            chatMessages.append(ChatMessage(role: "system", content: "✓ Note added to \(field)", timestamp: Date.now))
        default: break
        }
    }
}
