import Foundation

struct WorkoutExercise: Codable, Identifiable {
    let id = UUID()
    var name: String
    var sets: Int
    var reps: Int
    var restSeconds: Int
    var notes: String?
    var instructions: [String] = []

    enum CodingKeys: String, CodingKey {
        case name, sets, reps, instructions
        case restSeconds = "rest_seconds"
        case notes
    }
}

struct WorkoutPlan: Codable, Identifiable {
    let id = UUID()
    var exercises: [WorkoutExercise]
    var totalDurationMinutes: Int
    var difficulty: String
    var focus: String
    var coachTip: String
    var warmup: String?
    var cooldown: String?

    enum CodingKeys: String, CodingKey {
        case exercises
        case totalDurationMinutes = "total_duration_minutes"
        case difficulty, focus
        case coachTip = "coach_tip"
        case warmup, cooldown
    }
}

struct GroqMessage: Codable  { var role: String; var content: String }
struct GroqChoice: Codable   { var message: GroqMessage }
struct GroqResponse: Codable { var choices: [GroqChoice] }
