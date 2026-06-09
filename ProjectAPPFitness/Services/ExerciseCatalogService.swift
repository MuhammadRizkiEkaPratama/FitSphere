import Foundation

@MainActor
class ExerciseCatalogService: ObservableObject {
    static let shared = ExerciseCatalogService()

    @Published var exercises: [CatalogExercise] = ExerciseCatalog.all
    @Published var isLoading  = false
    @Published var lastError: String? = nil

    private let baseURL        = "https://wger.de/api/v2"
    private let cacheKey       = "fitsphere_exercise_catalog_wger"
    private let cacheExpiryKey = "fitsphere_catalog_expiry_wger"
    private let cacheDays: Double = 7

    private init() { loadFromCache() }

    // MARK: – Public

    func fetchIfNeeded() async {
        if let expiry = UserDefaults.standard.object(forKey: cacheExpiryKey) as? Date,
           expiry > Date(),
           exercises.count > ExerciseCatalog.all.count {
            return
        }
        await fetchAll()
    }

    func fetchAll() async {
        guard !isLoading else { return }
        isLoading = true
        lastError = nil

        // Category IDs: 8=Arms, 9=Legs, 10=Abs, 11=Chest, 12=Back, 13=Shoulders, 14=Calves
        let categoryIds = [8, 9, 10, 11, 12, 13, 14]
        var exerciseIds: [Int] = []

        for catId in categoryIds {
            let ids = await fetchExerciseIds(categoryId: catId, limit: 15)
            exerciseIds.append(contentsOf: ids)
            try? await Task.sleep(nanoseconds: 100_000_000) // 0.1s
        }

        if exerciseIds.isEmpty {
            lastError = "Could not load exercises from Wger. Using local catalog."
            exercises = ExerciseCatalog.all
            isLoading = false
            return
        }

        var fetched: [CatalogExercise] = []
        for id in exerciseIds.prefix(60) {
            if let exercise = await fetchExerciseInfo(id: id) {
                fetched.append(exercise)
            }
            try? await Task.sleep(nanoseconds: 100_000_000) // 0.1s
        }

        if fetched.isEmpty {
            lastError = "Could not load exercise details. Using local catalog."
            exercises = ExerciseCatalog.all
            isLoading = false
            return
        }

        // Pose-detectable hardcoded exercises always stay at top
        let poseExercises = ExerciseCatalog.all.filter { $0.poseDetectable }
        var seen = Set<String>(poseExercises.map { $0.name.lowercased() })
        let apiExercises = fetched.filter { seen.insert($0.name.lowercased()).inserted }
        exercises = poseExercises + apiExercises

        saveToCache()
        isLoading = false
    }

    func clearCache() {
        UserDefaults.standard.removeObject(forKey: cacheKey)
        UserDefaults.standard.removeObject(forKey: cacheExpiryKey)
        exercises = ExerciseCatalog.all
        Task { await fetchAll() }
    }

    // MARK: – Network

    private func fetchExerciseIds(categoryId: Int, limit: Int) async -> [Int] {
        guard let url = URL(string:
            "\(baseURL)/exercise/?format=json&language=2&category=\(categoryId)&limit=\(limit)"
        ) else { return [] }

        guard
            let (data, _) = try? await URLSession.shared.data(from: url),
            let list = try? JSONDecoder().decode(WgerExerciseList.self, from: data)
        else { return [] }

        return list.results
            .filter { $0.name != nil && !($0.name!.isEmpty) }
            .map { $0.id }
    }

    private func fetchExerciseInfo(id: Int) async -> CatalogExercise? {
        guard let url = URL(string:
            "\(baseURL)/exerciseinfo/\(id)/?format=json"
        ) else { return nil }

        guard
            let (data, response) = try? await URLSession.shared.data(from: url),
            let http = response as? HTTPURLResponse,
            http.statusCode == 200,
            let info = try? JSONDecoder().decode(WgerExerciseInfo.self, from: data)
        else { return nil }

        let englishName = info.translations
            .first(where: { $0.language == 2 })?.name ?? ""
        guard !englishName.isEmpty else { return nil }

        return CatalogExercise.fromWger(info, name: englishName)
    }

    // MARK: – Cache

    private func saveToCache() {
        let dicts: [[String: Any]] = exercises.map { ex in
            [
                "name":           ex.name,
                "muscleGroup":    ex.muscleGroup,
                "poseDetectable": ex.poseDetectable,
                "icon":           ex.icon,
                "sets":           ex.sets,
                "reps":           ex.reps,
                "restSeconds":    ex.restSeconds,
                "instructions":   ex.instructions,
                "tips":           ex.tips,
                "targetMuscles":  ex.targetMuscles
            ]
        }
        if let data = try? JSONSerialization.data(withJSONObject: dicts) {
            UserDefaults.standard.set(data, forKey: cacheKey)
            UserDefaults.standard.set(
                Date().addingTimeInterval(cacheDays * 86_400),
                forKey: cacheExpiryKey
            )
        }
    }

    private func loadFromCache() {
        guard
            let data  = UserDefaults.standard.data(forKey: cacheKey),
            let array = try? JSONSerialization.jsonObject(with: data) as? [[String: Any]]
        else { return }

        let cached: [CatalogExercise] = array.compactMap { dict in
            guard
                let name         = dict["name"]           as? String,
                let muscleGroup  = dict["muscleGroup"]    as? String,
                let poseDetect   = dict["poseDetectable"] as? Bool,
                let icon         = dict["icon"]           as? String,
                let sets         = dict["sets"]           as? Int,
                let reps         = dict["reps"]           as? String,
                let rest         = dict["restSeconds"]    as? Int,
                let instructions = dict["instructions"]   as? [String],
                let tips         = dict["tips"]           as? [String],
                let muscles      = dict["targetMuscles"]  as? [String]
            else { return nil }
            return CatalogExercise(
                name:           name,
                muscleGroup:    muscleGroup,
                poseDetectable: poseDetect,
                icon:           icon,
                sets:           sets,
                reps:           reps,
                restSeconds:    rest,
                instructions:   instructions,
                tips:           tips,
                targetMuscles:  muscles
            )
        }
        if !cached.isEmpty { exercises = cached }
    }
}
