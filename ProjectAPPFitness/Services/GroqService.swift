import Foundation

class GroqService {
    private let apiKey = "YOUR_GROQ_API_KEY_HERE"
    private let endpoint = "https://api.groq.com/openai/v1/chat/completions"
    private let model    = "llama-3.3-70b-versatile"

    // MARK: – Public API

    func getWorkoutRecommendation(
        name: String, age: Int, weightKg: Double,
        fitnessGoal: String, fitnessLevel: String,
        caloriesBurned: Double, dailyCalorieGoal: Int
    ) async throws -> WorkoutPlan {
        let prompt = buildWorkoutPrompt(
            name: name, age: age, weightKg: weightKg,
            fitnessGoal: fitnessGoal, fitnessLevel: fitnessLevel,
            caloriesBurned: caloriesBurned, dailyCalorieGoal: dailyCalorieGoal
        )
        let messages = [
            GroqMessage(role: "system", content: "You are a professional fitness coach. Respond ONLY with valid JSON — no markdown fences, no extra text."),
            GroqMessage(role: "user", content: prompt),
        ]
        let raw     = try await sendRequest(messages: messages, maxTokens: 1200)
        let cleaned = stripMarkdown(raw)
        guard let data = cleaned.data(using: .utf8) else { throw GroqError.invalidResponse }
        return try JSONDecoder().decode(WorkoutPlan.self, from: data)
    }

    func sendRawMessage(prompt: String) async throws -> String {
        let messages = [GroqMessage(role: "user", content: prompt)]
        return try await sendRequest(messages: messages, maxTokens: 800)
    }

    func getCoachMessage(
        userMessage: String,
        workoutPlan: WorkoutPlan?,
        fitnessGoal: String
    ) async throws -> String {
        var system = "You are FitSphere AI coach, friendly and motivating. Keep replies concise."
        if let plan = workoutPlan {
            system += " The user is doing: \(plan.focus) (\(plan.difficulty), \(plan.totalDurationMinutes) min)."
        }
        let messages = [
            GroqMessage(role: "system", content: system),
            GroqMessage(role: "user",   content: userMessage),
        ]
        return try await sendRequest(messages: messages, maxTokens: 300)
    }

    func getCoachMessageWithActions(
        userMessage: String,
        workoutPlan: WorkoutPlan?,
        profile: UserProfile
    ) async throws -> CoachResponse {
        let system = """
        You are FitSphere AI Coach. You MUST always respond with valid JSON.
        No exceptions. No markdown. No extra text outside the JSON.

        Response format (always exactly this structure):
        {"message": "your reply here", "actions": []}

        Available actions (only include when user explicitly requests a change):
        {"type": "update_profile", "field": "fitnessGoal", "value": "muscle_gain"}
        {"type": "update_profile", "field": "fitnessLevel", "value": "beginner"}
        {"type": "update_profile", "field": "dailyCalorieGoal", "value": "2000"}
        {"type": "update_profile", "field": "weightKg", "value": "60.0"}
        {"type": "update_profile", "field": "heightCm", "value": "170"}
        {"type": "update_profile", "field": "age", "value": "22"}
        {"type": "update_profile", "field": "name", "value": "Rizki"}
        {"type": "regenerate_plan"}
        {"type": "add_note", "field": "EXACT_EXERCISE_NAME", "note": "your note"}

        Valid fitnessGoal values: muscle_gain, weight_loss, general_fitness, endurance
        Valid fitnessLevel values: beginner, intermediate, advanced

        User profile:
        - Name: \(profile.name)
        - Age: \(profile.age)
        - Weight: \(String(format: "%.1f", profile.weightKg)) kg
        - Height: \(profile.heightCm) cm
        - Goal: \(profile.fitnessGoal)
        - Level: \(profile.fitnessLevel)
        - Calorie goal: \(profile.dailyCalorieGoal) kcal
        \(workoutPlan.map { "- Current workout: \($0.focus) (\($0.difficulty))" } ?? "- No workout plan yet")

        Rules:
        1. ALWAYS return JSON. Even for greetings.
        2. actions array is EMPTY [] unless user explicitly asks to change something.
        3. Keep message friendly, concise, motivating.
        4. If user says "change my goal to X" or "I want to lose weight" → include update_profile action.
        5. If user says "give me a new workout" or "refresh my plan" → include regenerate_plan action.
        6. If user says "change my weight to X" or "I weigh X kg" → update_profile weightKg.
        7. If user says "I am X cm tall" or "change my height" → update_profile heightCm.
        8. If user says "I am X years old" or "change my age" → update_profile age.
        9. If user says "call me X" or "my name is X" → update_profile name.
        """
        let messages = [
            GroqMessage(role: "system", content: system),
            GroqMessage(role: "user",   content: userMessage),
        ]
        let raw     = try await sendRequest(messages: messages, maxTokens: 400)
        let cleaned = stripMarkdown(raw)

        // Try direct JSON decode
        if let data = cleaned.data(using: .utf8),
           let response = try? JSONDecoder().decode(CoachResponse.self, from: data) {
            return response
        }

        // Try to extract JSON from within the text (in case model adds preamble)
        if let jsonStart = cleaned.firstIndex(of: "{"),
           let jsonEnd = cleaned.lastIndex(of: "}") {
            let jsonSubstring = String(cleaned[jsonStart...jsonEnd])
            if let data = jsonSubstring.data(using: .utf8),
               let response = try? JSONDecoder().decode(CoachResponse.self, from: data) {
                return response
            }
        }

        // Final fallback — treat entire response as message
        return CoachResponse(message: cleaned, actions: nil)
    }

    // MARK: – Private helpers

    private func buildWorkoutPrompt(
        name: String, age: Int, weightKg: Double,
        fitnessGoal: String, fitnessLevel: String,
        caloriesBurned: Double, dailyCalorieGoal: Int
    ) -> String {
        """
        Create a personalised workout for:
        - Name: \(name.isEmpty ? "User" : name), Age: \(age), Weight: \(String(format: "%.1f", weightKg)) kg
        - Goal: \(fitnessGoal.replacing("_", with: " ")), Level: \(fitnessLevel)
        - Calories burned today: \(Int(caloriesBurned)) / \(dailyCalorieGoal) kcal target

        Return ONLY this JSON (no markdown):
        {
          "exercises": [
            {
              "name": "...",
              "sets": 3,
              "reps": 12,
              "rest_seconds": 60,
              "notes": "...",
              "instructions": [
                "Step 1: ...",
                "Step 2: ...",
                "Step 3: ..."
              ]
            }
          ],
          "total_duration_minutes": 40,
          "difficulty": "Intermediate",
          "focus": "Upper Body Strength",
          "coach_tip": "...",
          "warmup": "5 min light cardio",
          "cooldown": "5 min stretching"
        }
        Include 4-6 exercises suited to the user's level and goal.
        Include 3-4 step-by-step instructions per exercise explaining proper form and technique.
        """
    }

    private func sendRequest(messages: [GroqMessage], maxTokens: Int) async throws -> String {
        guard let url = URL(string: endpoint) else { throw GroqError.invalidURL }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json",  forHTTPHeaderField: "Content-Type")

        let body: [String: Any] = [
            "model": model,
            "messages": messages.map { ["role": $0.role, "content": $0.content] },
            "max_tokens": maxTokens,
            "temperature": 0.7,
        ]
        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let http = response as? HTTPURLResponse else { throw GroqError.invalidResponse }
        if http.statusCode == 429 { throw GroqError.rateLimited }
        guard http.statusCode == 200 else {
            let body = String(data: data, encoding: .utf8) ?? ""
            throw GroqError.httpError(http.statusCode, body)
        }

        let parsed = try JSONDecoder().decode(GroqResponse.self, from: data)
        guard let content = parsed.choices.first?.message.content else { throw GroqError.emptyResponse }
        return content
    }

    // Strip ```json … ``` or ``` … ``` wrapping that LLMs sometimes add
    private func stripMarkdown(_ text: String) -> String {
        var s = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if s.hasPrefix("```json") { s = String(s.dropFirst(7)) }
        else if s.hasPrefix("```") { s = String(s.dropFirst(3)) }
        if s.hasSuffix("```") { s = String(s.dropLast(3)) }
        return s.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}

struct CoachAction: Codable {
    var type: String
    var field: String?
    var value: String?
    var note: String?
}

struct CoachResponse: Codable {
    var message: String
    var actions: [CoachAction]?
}

enum GroqError: LocalizedError {
    case invalidURL, invalidResponse, emptyResponse, rateLimited
    case httpError(Int, String)

    var errorDescription: String? {
        switch self {
        case .invalidURL:             return "Invalid API URL."
        case .invalidResponse:        return "Could not parse the AI response."
        case .emptyResponse:          return "No response from AI coach."
        case .rateLimited:            return "Too many requests — please wait a moment and try again."
        case .httpError(let c, let body):
            if c == 401 { return "Invalid Groq API key (HTTP 401)." }
            if c == 400 { return "Bad request (HTTP 400) — model may be unavailable." }
            return "Groq error (HTTP \(c)): \(body.prefix(120))"
        }
    }
}
