import Foundation

struct CatalogExercise: Identifiable {
    let id = UUID()
    let name: String
    let muscleGroup: String
    let poseDetectable: Bool
    let icon: String
    let sets: Int
    let reps: String
    let restSeconds: Int
    let instructions: [String]
    let tips: [String]
    let targetMuscles: [String]
}

// MARK: – Hardcoded fallback catalog (used when API is unavailable)

struct ExerciseCatalog {
    static let all: [CatalogExercise] = [

        // MARK: Upper Body
        CatalogExercise(
            name: "Push-ups", muscleGroup: "upper", poseDetectable: true,
            icon: "figure.strengthtraining.traditional",
            sets: 3, reps: "12", restSeconds: 60,
            instructions: [
                "Start in a high plank with hands slightly wider than shoulder-width.",
                "Keep your body in a straight line from head to heels.",
                "Lower your chest toward the floor by bending your elbows.",
                "Push back up to the starting position, fully extending your arms."
            ],
            tips: [
                "Keep your core tight throughout the movement.",
                "Don't let your hips sag or pike up.",
                "Control the descent — 2 seconds down, 1 second up."
            ],
            targetMuscles: ["Chest", "Triceps", "Shoulders", "Core"]
        ),
        CatalogExercise(
            name: "Pull-ups", muscleGroup: "upper", poseDetectable: false,
            icon: "figure.strengthtraining.traditional",
            sets: 3, reps: "8", restSeconds: 90,
            instructions: [
                "Grip the bar slightly wider than shoulder-width, palms facing away.",
                "Hang with arms fully extended and shoulders engaged.",
                "Pull yourself up until your chin clears the bar.",
                "Lower yourself slowly back to a full hang."
            ],
            tips: [
                "Initiate the pull by depressing your shoulder blades first.",
                "Avoid swinging or kipping for strict form.",
                "Cross your feet and bend your knees to reduce swinging."
            ],
            targetMuscles: ["Lats", "Biceps", "Rhomboids", "Core"]
        ),
        CatalogExercise(
            name: "Shoulder Press", muscleGroup: "upper", poseDetectable: false,
            icon: "dumbbell",
            sets: 3, reps: "10", restSeconds: 60,
            instructions: [
                "Hold dumbbells at shoulder height, palms facing forward.",
                "Sit or stand with a neutral spine.",
                "Press the dumbbells overhead until arms are fully extended.",
                "Lower back to shoulder height under control."
            ],
            tips: [
                "Don't arch your lower back — engage your core.",
                "Keep wrists stacked directly above elbows at the start.",
                "Exhale as you press up."
            ],
            targetMuscles: ["Shoulders", "Triceps", "Upper Traps"]
        ),
        CatalogExercise(
            name: "Bicep Curls", muscleGroup: "upper", poseDetectable: false,
            icon: "dumbbell",
            sets: 3, reps: "12", restSeconds: 45,
            instructions: [
                "Stand with dumbbells at your sides, palms facing forward.",
                "Keep your elbows close to your torso.",
                "Curl the weights toward your shoulders by flexing your biceps.",
                "Lower back to the starting position under control."
            ],
            tips: [
                "Don't swing — keep upper arms stationary.",
                "Squeeze at the top for a full contraction.",
                "Supinate your wrists at the top for better activation."
            ],
            targetMuscles: ["Biceps", "Forearms"]
        ),
        CatalogExercise(
            name: "Tricep Dips", muscleGroup: "upper", poseDetectable: false,
            icon: "figure.strengthtraining.traditional",
            sets: 3, reps: "12", restSeconds: 60,
            instructions: [
                "Place hands on a bench or chair behind you, fingers forward.",
                "Extend your legs out in front, heels on the floor.",
                "Lower your body by bending your elbows to about 90 degrees.",
                "Push back up by straightening your arms."
            ],
            tips: [
                "Keep your back close to the bench throughout.",
                "Don't let your shoulders shrug up toward your ears.",
                "For more difficulty, elevate your feet."
            ],
            targetMuscles: ["Triceps", "Chest", "Front Deltoids"]
        ),
        CatalogExercise(
            name: "Dumbbell Rows", muscleGroup: "upper", poseDetectable: false,
            icon: "dumbbell",
            sets: 3, reps: "12", restSeconds: 60,
            instructions: [
                "Place one knee and hand on a bench for support.",
                "Hold a dumbbell in the opposite hand, arm fully extended.",
                "Pull the dumbbell toward your hip, leading with your elbow.",
                "Lower back to the starting position under control."
            ],
            tips: [
                "Don't rotate your torso — keep hips square.",
                "Squeeze your lat at the top of the movement.",
                "Keep the dumbbell close to your body throughout."
            ],
            targetMuscles: ["Lats", "Rhomboids", "Biceps", "Rear Deltoids"]
        ),
        CatalogExercise(
            name: "Lateral Raises", muscleGroup: "upper", poseDetectable: false,
            icon: "dumbbell",
            sets: 3, reps: "15", restSeconds: 45,
            instructions: [
                "Stand with dumbbells at your sides, slight bend in elbows.",
                "Raise your arms out to the sides until they are parallel to the floor.",
                "Pause briefly at the top.",
                "Lower the dumbbells back down slowly."
            ],
            tips: [
                "Lead with your elbows, not your wrists.",
                "Avoid shrugging your shoulders — keep them depressed.",
                "Use lighter weight and focus on the mind-muscle connection."
            ],
            targetMuscles: ["Lateral Deltoids", "Traps"]
        ),

        // MARK: Lower Body
        CatalogExercise(
            name: "Squats", muscleGroup: "lower", poseDetectable: true,
            icon: "figure.strengthtraining.traditional",
            sets: 4, reps: "12", restSeconds: 90,
            instructions: [
                "Stand with feet shoulder-width apart, toes slightly out.",
                "Brace your core and keep your chest up.",
                "Push your hips back and bend your knees, lowering until thighs are parallel.",
                "Drive through your heels to return to standing."
            ],
            tips: [
                "Keep your knees tracking over your toes.",
                "Don't let your heels rise off the floor.",
                "Aim for thighs parallel to the floor or lower."
            ],
            targetMuscles: ["Quads", "Glutes", "Hamstrings", "Core"]
        ),
        CatalogExercise(
            name: "Lunges", muscleGroup: "lower", poseDetectable: true,
            icon: "figure.walk",
            sets: 3, reps: "12 each", restSeconds: 60,
            instructions: [
                "Stand tall with feet together.",
                "Step one foot forward, lowering your back knee toward the floor.",
                "Front thigh should be parallel to the floor, knee above ankle.",
                "Push off your front foot to return to standing."
            ],
            tips: [
                "Keep your torso upright — don't lean forward.",
                "Control the descent; don't let the knee slam down.",
                "Alternate legs or do all reps on one side then switch."
            ],
            targetMuscles: ["Quads", "Glutes", "Hamstrings", "Calves"]
        ),
        CatalogExercise(
            name: "Deadlift", muscleGroup: "lower", poseDetectable: false,
            icon: "dumbbell",
            sets: 4, reps: "8", restSeconds: 120,
            instructions: [
                "Stand with feet hip-width apart, bar over mid-foot.",
                "Hinge at the hips and grip the bar just outside your knees.",
                "Brace your core, keep your back flat, and drive through your heels.",
                "Lock out at the top — hips and knees fully extended."
            ],
            tips: [
                "Keep the bar close to your body throughout the lift.",
                "Don't round your lower back — maintain a neutral spine.",
                "Think 'push the floor away' rather than pulling the bar."
            ],
            targetMuscles: ["Hamstrings", "Glutes", "Lower Back", "Traps"]
        ),
        CatalogExercise(
            name: "Glute Bridges", muscleGroup: "lower", poseDetectable: false,
            icon: "figure.cooldown",
            sets: 3, reps: "15", restSeconds: 45,
            instructions: [
                "Lie on your back with knees bent and feet flat, hip-width apart.",
                "Press through your heels and squeeze your glutes to lift your hips.",
                "Create a straight line from shoulders to knees at the top.",
                "Lower your hips back to the floor under control."
            ],
            tips: [
                "Squeeze your glutes hard at the top — don't just push with your legs.",
                "Keep your chin tucked to avoid neck strain.",
                "Add a barbell or dumbbell across your hips to increase resistance."
            ],
            targetMuscles: ["Glutes", "Hamstrings", "Core"]
        ),
        CatalogExercise(
            name: "Calf Raises", muscleGroup: "lower", poseDetectable: false,
            icon: "figure.walk",
            sets: 4, reps: "20", restSeconds: 45,
            instructions: [
                "Stand with the balls of your feet on an elevated surface.",
                "Let your heels drop below the platform to stretch your calves.",
                "Rise up as high as possible onto your toes.",
                "Hold for a moment at the top, then lower slowly."
            ],
            tips: [
                "Use a full range of motion — stretch at the bottom.",
                "Do them slowly; calves respond well to time under tension.",
                "Add weight once bodyweight becomes too easy."
            ],
            targetMuscles: ["Gastrocnemius", "Soleus"]
        ),

        // MARK: Core
        CatalogExercise(
            name: "Plank Hold", muscleGroup: "core", poseDetectable: true,
            icon: "figure.core.training",
            sets: 3, reps: "30 sec", restSeconds: 45,
            instructions: [
                "Place forearms on the floor with elbows directly below shoulders.",
                "Extend your legs behind you, resting on the balls of your feet.",
                "Keep your body in a straight line from head to heels.",
                "Hold this position while breathing steadily."
            ],
            tips: [
                "Squeeze your glutes and quads — don't just rely on your arms.",
                "Don't let your hips sag or rise.",
                "Look at the floor to keep your neck neutral."
            ],
            targetMuscles: ["Core", "Shoulders", "Glutes", "Back"]
        ),
        CatalogExercise(
            name: "Bicycle Crunches", muscleGroup: "core", poseDetectable: false,
            icon: "figure.core.training",
            sets: 3, reps: "20", restSeconds: 45,
            instructions: [
                "Lie on your back with hands lightly behind your head.",
                "Lift your shoulders off the floor and bring one knee toward your chest.",
                "Rotate your opposite elbow toward the raised knee.",
                "Alternate sides in a pedaling motion."
            ],
            tips: [
                "Don't pull on your neck — let your abs do the work.",
                "Move slowly and with control; avoid rushing.",
                "Keep your lower back pressed into the floor."
            ],
            targetMuscles: ["Obliques", "Rectus Abdominis", "Hip Flexors"]
        ),
        CatalogExercise(
            name: "Mountain Climbers", muscleGroup: "core", poseDetectable: false,
            icon: "figure.hiking",
            sets: 3, reps: "30 sec", restSeconds: 45,
            instructions: [
                "Start in a high plank position, wrists under shoulders.",
                "Drive one knee toward your chest.",
                "Quickly switch legs, extending the first back as you bring the other forward.",
                "Continue alternating at a rapid pace."
            ],
            tips: [
                "Keep your hips level — don't let them bounce up.",
                "The faster you go, the more cardiovascular the benefit.",
                "Breathe rhythmically; don't hold your breath."
            ],
            targetMuscles: ["Core", "Hip Flexors", "Shoulders", "Quads"]
        ),

        // MARK: Full Body
        CatalogExercise(
            name: "Burpees", muscleGroup: "full", poseDetectable: false,
            icon: "figure.mixed.cardio",
            sets: 3, reps: "10", restSeconds: 90,
            instructions: [
                "Stand with feet shoulder-width apart.",
                "Drop into a squat and place hands on the floor.",
                "Jump your feet back to a high plank position.",
                "Do a push-up, then jump your feet back toward your hands and explode upward."
            ],
            tips: [
                "Modify by stepping feet back instead of jumping if needed.",
                "Land softly to protect your joints.",
                "Maintain a strong plank position during the push-up phase."
            ],
            targetMuscles: ["Full Body", "Chest", "Quads", "Core", "Shoulders"]
        ),
        CatalogExercise(
            name: "Kettlebell Swings", muscleGroup: "full", poseDetectable: false,
            icon: "dumbbell",
            sets: 4, reps: "15", restSeconds: 75,
            instructions: [
                "Stand with feet hip-width apart, kettlebell on the floor in front.",
                "Hinge at the hips and grip the kettlebell with both hands.",
                "Hike it back between your legs then drive your hips forward explosively.",
                "Let the bell swing to chest height, then hinge back to repeat."
            ],
            tips: [
                "Power comes from your hips, not your arms.",
                "Keep your spine neutral throughout — don't round your back.",
                "Squeeze your glutes hard at the top of the swing."
            ],
            targetMuscles: ["Glutes", "Hamstrings", "Core", "Shoulders", "Back"]
        )
    ]
}

// MARK: – Wger REST API response models

struct WgerExerciseList: Codable {
    let count: Int
    let next: String?
    let results: [WgerExercise]
}

struct WgerExercise: Codable {
    let id: Int
    let name: String?
    let category: WgerCategory?
    let muscles: [WgerMuscle]
    let musclesSecondary: [WgerMuscle]

    enum CodingKeys: String, CodingKey {
        case id, name, category, muscles
        case musclesSecondary = "muscles_secondary"
    }
}

struct WgerCategory: Codable {
    let id: Int
    let name: String
}

struct WgerMuscle: Codable {
    let id: Int
    let nameEn: String

    enum CodingKeys: String, CodingKey {
        case id
        case nameEn = "name_en"
    }
}

struct WgerExerciseInfo: Codable {
    let id: Int
    let category: WgerCategory?
    let muscles: [WgerMuscle]
    let musclesSecondary: [WgerMuscle]
    let translations: [WgerTranslation]

    enum CodingKeys: String, CodingKey {
        case id, category, muscles, translations
        case musclesSecondary = "muscles_secondary"
    }
}

struct WgerTranslation: Codable {
    let language: Int
    let name: String
    let description: String
}

// MARK: – Mapping Wger → CatalogExercise

extension CatalogExercise {
    static func fromWger(_ info: WgerExerciseInfo, name: String) -> CatalogExercise {
        let muscleGroup: String = {
            let cat = info.category?.name.lowercased() ?? ""
            switch cat {
            case "chest", "back", "shoulders", "arms", "biceps", "triceps":
                return "upper"
            case "legs", "glutes", "calves":
                return "lower"
            case "abs", "core":
                return "core"
            default:
                let muscleNames = info.muscles.map { $0.nameEn.lowercased() }
                if muscleNames.contains(where: {
                    $0.contains("chest") || $0.contains("bicep") ||
                    $0.contains("tricep") || $0.contains("shoulder") ||
                    $0.contains("lat") || $0.contains("back")
                }) { return "upper" }
                if muscleNames.contains(where: {
                    $0.contains("quad") || $0.contains("hamstring") ||
                    $0.contains("glute") || $0.contains("calf") ||
                    $0.contains("calves")
                }) { return "lower" }
                if muscleNames.contains(where: {
                    $0.contains("abs") || $0.contains("oblique") ||
                    $0.contains("core")
                }) { return "core" }
                return "full"
            }
        }()

        let poseDetectable: Bool = {
            let lower = name.lowercased()
            return lower.contains("squat") || lower.contains("push") ||
                   lower.contains("lunge") || lower.contains("plank")
        }()

        let icon: String = {
            switch muscleGroup {
            case "upper": return "figure.strengthtraining.traditional"
            case "lower": return "figure.walk"
            case "core":  return "figure.core.training"
            default:      return "figure.mixed.cardio"
            }
        }()

        let englishDesc = info.translations
            .first(where: { $0.language == 2 })?.description ?? ""
        let plainText = englishDesc
            .replacingOccurrences(of: "<[^>]+>", with: " ", options: .regularExpression)
            .replacingOccurrences(of: "&nbsp;", with: " ")
            .replacingOccurrences(of: "&amp;",  with: "&")
            .trimmingCharacters(in: .whitespacesAndNewlines)

        let sentences = plainText
            .components(separatedBy: ". ")
            .map    { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { $0.count > 10 }
            .prefix(4)
            .map    { $0.hasSuffix(".") ? $0 : $0 + "." }

        let targetMuscles = (info.muscles + info.musclesSecondary).map { $0.nameEn }

        return CatalogExercise(
            name:           name,
            muscleGroup:    muscleGroup,
            poseDetectable: poseDetectable,
            icon:           icon,
            sets:           3,
            reps:           muscleGroup == "core" ? "15" : "12",
            restSeconds:    muscleGroup == "core" ? 45 : 60,
            instructions:   Array(sentences),
            tips:           [],
            targetMuscles:  targetMuscles.isEmpty ? [muscleGroup.capitalized] : targetMuscles
        )
    }
}
