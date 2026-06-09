import Foundation

struct WorkoutTemplate: Identifiable {
    let id = UUID()
    let name: String
    let category: String      // "Strength" | "Cardio" | "HIIT" | "Mobility" | "Beginner"
    let difficulty: String    // "Beginner" | "Intermediate" | "Advanced"
    let durationMinutes: Int
    let colorTag: String
    let icon: String
    let exercises: [String]
    let description: String
}

struct WorkoutTemplateLibrary {
    static let all: [WorkoutTemplate] = [

        // STRENGTH
        WorkoutTemplate(
            name: "Push Day",
            category: "Strength",
            difficulty: "Intermediate",
            durationMinutes: 50,
            colorTag: "blue",
            icon: "figure.strengthtraining.traditional",
            exercises: ["Bench Press", "Push-ups", "Shoulder Press",
                        "Incline Dumbbell Press", "Tricep Dips", "Lateral Raises"],
            description: "Chest, shoulders, and triceps focused session."
        ),
        WorkoutTemplate(
            name: "Pull Day",
            category: "Strength",
            difficulty: "Intermediate",
            durationMinutes: 50,
            colorTag: "purple",
            icon: "figure.strengthtraining.traditional",
            exercises: ["Pull-ups", "Dumbbell Rows", "Bicep Curls",
                        "Lat Pulldown", "Face Pulls", "Hammer Curls"],
            description: "Back and biceps focused session."
        ),
        WorkoutTemplate(
            name: "Leg Day",
            category: "Strength",
            difficulty: "Intermediate",
            durationMinutes: 55,
            colorTag: "orange",
            icon: "figure.walk",
            exercises: ["Squats", "Lunges", "Deadlift",
                        "Leg Press", "Calf Raises", "Glute Bridges"],
            description: "Full lower body strength session."
        ),
        WorkoutTemplate(
            name: "Full Body Power",
            category: "Strength",
            difficulty: "Advanced",
            durationMinutes: 60,
            colorTag: "green",
            icon: "bolt.fill",
            exercises: ["Squats", "Bench Press", "Deadlift",
                        "Pull-ups", "Shoulder Press", "Lunges"],
            description: "Complete full body compound movements."
        ),
        WorkoutTemplate(
            name: "Upper Body",
            category: "Strength",
            difficulty: "Intermediate",
            durationMinutes: 45,
            colorTag: "blue",
            icon: "figure.strengthtraining.traditional",
            exercises: ["Push-ups", "Dumbbell Rows", "Shoulder Press",
                        "Bicep Curls", "Tricep Dips", "Lateral Raises"],
            description: "Upper body push and pull combined."
        ),
        WorkoutTemplate(
            name: "Core Crusher",
            category: "Strength",
            difficulty: "Intermediate",
            durationMinutes: 30,
            colorTag: "purple",
            icon: "figure.core.training",
            exercises: ["Plank Hold", "Bicycle Crunches", "Sit-ups",
                        "Leg Raises", "Russian Twists", "Mountain Climbers"],
            description: "Intense core and abs session."
        ),

        // HIIT
        WorkoutTemplate(
            name: "HIIT Blast",
            category: "HIIT",
            difficulty: "Advanced",
            durationMinutes: 30,
            colorTag: "orange",
            icon: "flame.fill",
            exercises: ["Burpees", "Jump Rope", "Mountain Climbers",
                        "Box Jumps", "Battle Ropes", "Bicycle Crunches"],
            description: "High intensity intervals for maximum calorie burn."
        ),
        WorkoutTemplate(
            name: "Tabata Circuit",
            category: "HIIT",
            difficulty: "Intermediate",
            durationMinutes: 25,
            colorTag: "orange",
            icon: "timer",
            exercises: ["Push-ups", "Squats", "Mountain Climbers",
                        "Burpees", "Lunges", "Plank Hold"],
            description: "20 sec on, 10 sec rest. 8 rounds per exercise."
        ),
        WorkoutTemplate(
            name: "Fat Burner",
            category: "HIIT",
            difficulty: "Intermediate",
            durationMinutes: 35,
            colorTag: "orange",
            icon: "flame.fill",
            exercises: ["Jump Rope", "Burpees", "Box Jumps",
                        "Battle Ropes", "Mountain Climbers", "Bicycle Crunches"],
            description: "Cardio-heavy session for fat loss."
        ),

        // CARDIO
        WorkoutTemplate(
            name: "Cardio Endurance",
            category: "Cardio",
            difficulty: "Beginner",
            durationMinutes: 40,
            colorTag: "green",
            icon: "heart.fill",
            exercises: ["Jump Rope", "Step-ups", "Calf Raises",
                        "Mountain Climbers", "Bicycle Crunches"],
            description: "Steady-state cardio to build endurance."
        ),
        WorkoutTemplate(
            name: "Active Recovery",
            category: "Cardio",
            difficulty: "Beginner",
            durationMinutes: 30,
            colorTag: "green",
            icon: "figure.walk",
            exercises: ["Step-ups", "Calf Raises", "Glute Bridges",
                        "Leg Raises", "Russian Twists"],
            description: "Light movement to aid muscle recovery."
        ),

        // MOBILITY
        WorkoutTemplate(
            name: "Morning Mobility",
            category: "Mobility",
            difficulty: "Beginner",
            durationMinutes: 20,
            colorTag: "blue",
            icon: "figure.cooldown",
            exercises: ["Glute Bridges", "Leg Raises", "Russian Twists",
                        "Plank Hold", "Calf Raises"],
            description: "Gentle morning activation and flexibility."
        ),
        WorkoutTemplate(
            name: "Stretch & Recover",
            category: "Mobility",
            difficulty: "Beginner",
            durationMinutes: 25,
            colorTag: "blue",
            icon: "figure.flexibility",
            exercises: ["Glute Bridges", "Leg Raises", "Russian Twists",
                        "Plank Hold", "Step-ups"],
            description: "Full body stretching and mobility work."
        ),

        // BEGINNER
        WorkoutTemplate(
            name: "Beginner Total Body",
            category: "Beginner",
            difficulty: "Beginner",
            durationMinutes: 30,
            colorTag: "green",
            icon: "star.fill",
            exercises: ["Bodyweight Squats", "Push-ups", "Glute Bridges",
                        "Plank Hold", "Lunges", "Bicycle Crunches"],
            description: "Perfect starting point for fitness beginners."
        ),
        WorkoutTemplate(
            name: "Beginner Upper",
            category: "Beginner",
            difficulty: "Beginner",
            durationMinutes: 25,
            colorTag: "blue",
            icon: "star.fill",
            exercises: ["Push-ups", "Dumbbell Rows", "Shoulder Press",
                        "Bicep Curls", "Plank Hold"],
            description: "Easy upper body introduction for newcomers."
        ),
        WorkoutTemplate(
            name: "Beginner Cardio",
            category: "Beginner",
            difficulty: "Beginner",
            durationMinutes: 20,
            colorTag: "orange",
            icon: "heart.fill",
            exercises: ["Step-ups", "Calf Raises", "Mountain Climbers",
                        "Jump Rope", "Bicycle Crunches"],
            description: "Low-impact cardio for beginners."
        ),
    ]

    static func templates(for category: String) -> [WorkoutTemplate] {
        guard category != "All" else { return all }
        return all.filter { $0.category == category }
    }

    static var categories: [String] {
        ["All", "Strength", "HIIT", "Cardio", "Mobility", "Beginner"]
    }
}
