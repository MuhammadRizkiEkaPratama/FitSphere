import SwiftUI
import FirebaseFirestore

class UserProfile: ObservableObject {

    // MARK: – Identity
    @Published var name: String {
        didSet { ud.set(name, forKey: "fitsphere_name"); syncToFirestore() }
    }
    @Published var gender: String {
        didSet { ud.set(gender, forKey: "fitsphere_gender"); syncToFirestore() }
    }
    @Published var age: Int {
        didSet { ud.set(age, forKey: "fitsphere_age"); syncToFirestore() }
    }

    // MARK: – Body Measurements
    @Published var weightKg: Double {
        didSet { ud.set(weightKg, forKey: "fitsphere_weightKg"); syncToFirestore() }
    }
    @Published var heightCm: Double {
        didSet { ud.set(heightCm, forKey: "fitsphere_heightCm"); syncToFirestore() }
    }
    @Published var targetWeightKg: Double {
        didSet { ud.set(targetWeightKg, forKey: "fitsphere_targetWeightKg"); syncToFirestore() }
    }

    // MARK: – Fitness Settings
    @Published var dailyCalorieGoal: Int {
        didSet { ud.set(dailyCalorieGoal, forKey: "fitsphere_dailyCalorieGoal"); syncToFirestore() }
    }
    @Published var fitnessGoal: String {
        didSet { ud.set(fitnessGoal, forKey: "fitsphere_fitnessGoal"); syncToFirestore() }
    }
    @Published var fitnessLevel: String {
        didSet { ud.set(fitnessLevel, forKey: "fitsphere_fitnessLevel"); syncToFirestore() }
    }
    @Published var activityLevel: String {
        didSet { ud.set(activityLevel, forKey: "fitsphere_activityLevel"); syncToFirestore() }
    }
    @Published var workoutsPerWeek: Int {
        didSet { ud.set(workoutsPerWeek, forKey: "fitsphere_workoutsPerWeek"); syncToFirestore() }
    }
    @Published var preferredWorkoutTime: String {
        didSet { ud.set(preferredWorkoutTime, forKey: "fitsphere_preferredWorkoutTime"); syncToFirestore() }
    }

    // MARK: – App State
    @Published var hasCompletedOnboarding: Bool {
        didSet { ud.set(hasCompletedOnboarding, forKey: "fitsphere_hasCompletedOnboarding"); syncToFirestore() }
    }

    // MARK: – Firebase-only fields (not cached in UserDefaults)
    @Published var email:    String   = ""
    @Published var joinDate: Date?    = nil

    private let ud = UserDefaults.standard
    private let db = Firestore.firestore()
    var firestoreUID: String? = nil

    // MARK: – Init

    init() {
        let d = UserDefaults.standard

        _name     = Published(wrappedValue: d.string(forKey: "fitsphere_name") ?? "")
        _gender   = Published(wrappedValue: d.string(forKey: "fitsphere_gender") ?? "male")

        let savedAge = d.integer(forKey: "fitsphere_age")
        _age = Published(wrappedValue: savedAge == 0 ? 25 : savedAge)

        let savedWeight = d.double(forKey: "fitsphere_weightKg")
        _weightKg = Published(wrappedValue: savedWeight == 0 ? 70.0 : savedWeight)

        let savedHeight = d.double(forKey: "fitsphere_heightCm")
        _heightCm = Published(wrappedValue: savedHeight == 0 ? 170.0 : savedHeight)

        _targetWeightKg = Published(wrappedValue: d.double(forKey: "fitsphere_targetWeightKg"))

        let savedCalories = d.integer(forKey: "fitsphere_dailyCalorieGoal")
        _dailyCalorieGoal = Published(wrappedValue: savedCalories == 0 ? 2000 : savedCalories)

        _fitnessGoal   = Published(wrappedValue: d.string(forKey: "fitsphere_fitnessGoal")   ?? "general_fitness")
        _fitnessLevel  = Published(wrappedValue: d.string(forKey: "fitsphere_fitnessLevel")  ?? "beginner")
        _activityLevel = Published(wrappedValue: d.string(forKey: "fitsphere_activityLevel") ?? "lightly_active")

        let savedWorkouts = d.integer(forKey: "fitsphere_workoutsPerWeek")
        _workoutsPerWeek = Published(wrappedValue: savedWorkouts == 0 ? 3 : savedWorkouts)

        _preferredWorkoutTime  = Published(wrappedValue: d.string(forKey: "fitsphere_preferredWorkoutTime") ?? "morning")
        _hasCompletedOnboarding = Published(wrappedValue: d.bool(forKey: "fitsphere_hasCompletedOnboarding"))
    }

    // MARK: – Computed Metrics

    var bmi: Double {
        guard heightCm > 0 else { return 0 }
        let hm = heightCm / 100.0
        return weightKg / (hm * hm)
    }

    var bmiCategory: String {
        switch bmi {
        case ..<18.5: return "Underweight"
        case 18.5..<25.0: return "Normal"
        case 25.0..<30.0: return "Overweight"
        default: return "Obese"
        }
    }

    var bmiColor: Color {
        switch bmi {
        case ..<18.5:     return Color(hex: "#3B82F6")
        case 18.5..<25.0: return Color(hex: "#10B981")
        case 25.0..<30.0: return Color(hex: "#F59E0B")
        default:          return Color(hex: "#EF4444")
        }
    }

    // Mifflin-St Jeor formula
    var bmr: Double {
        let base = 10 * weightKg + 6.25 * heightCm - 5.0 * Double(age)
        switch gender {
        case "male":   return base + 5
        case "female": return base - 161
        default:       return base - 78
        }
    }

    var activityMultiplier: Double {
        switch activityLevel {
        case "sedentary":         return 1.2
        case "lightly_active":    return 1.375
        case "moderately_active": return 1.55
        case "very_active":       return 1.725
        default:                  return 1.375
        }
    }

    var tdee: Int { Int(bmr * activityMultiplier) }

    var weightToGoal: Double {
        guard targetWeightKg > 0 else { return 0 }
        return weightKg - targetWeightKg
    }

    // MARK: – Firestore Sync

    func syncToFirestore() {
        guard let uid = firestoreUID else { return }
        let data: [String: Any] = [
            "name":                   name,
            "gender":                 gender,
            "age":                    age,
            "weightKg":               weightKg,
            "heightCm":               heightCm,
            "targetWeightKg":         targetWeightKg,
            "dailyCalorieGoal":       dailyCalorieGoal,
            "fitnessGoal":            fitnessGoal,
            "fitnessLevel":           fitnessLevel,
            "activityLevel":          activityLevel,
            "workoutsPerWeek":        workoutsPerWeek,
            "preferredWorkoutTime":   preferredWorkoutTime,
            "hasCompletedOnboarding": hasCompletedOnboarding,
            "updatedAt":              FieldValue.serverTimestamp()
        ]
        db.collection("users").document(uid).setData(data, merge: true)
    }

    func loadFromFirestore(uid: String) async {
        self.firestoreUID = uid
        do {
            let doc = try await db.collection("users").document(uid).getDocument()
            guard let data = doc.data() else {
                syncToFirestore()
                return
            }
            await MainActor.run {
                if let v = data["name"]                   as? String { self.name = v }
                if let v = data["gender"]                 as? String { self.gender = v }
                if let v = data["age"]                    as? Int    { self.age = v }
                if let v = data["weightKg"]               as? Double { self.weightKg = v }
                if let v = data["heightCm"]               as? Double { self.heightCm = v }
                if let v = data["targetWeightKg"]         as? Double { self.targetWeightKg = v }
                if let v = data["dailyCalorieGoal"]       as? Int    { self.dailyCalorieGoal = v }
                if let v = data["fitnessGoal"]            as? String { self.fitnessGoal = v }
                if let v = data["fitnessLevel"]           as? String { self.fitnessLevel = v }
                if let v = data["activityLevel"]          as? String { self.activityLevel = v }
                if let v = data["workoutsPerWeek"]        as? Int    { self.workoutsPerWeek = v }
                if let v = data["preferredWorkoutTime"]   as? String { self.preferredWorkoutTime = v }
                if let v = data["hasCompletedOnboarding"] as? Bool   { self.hasCompletedOnboarding = v }
                if let v = data["email"]                  as? String { self.email = v }
                if let ts = data["createdAt"] as? Timestamp           { self.joinDate = ts.dateValue() }
            }
        } catch {
            print("Firestore load error: \(error.localizedDescription)")
        }
    }
}
