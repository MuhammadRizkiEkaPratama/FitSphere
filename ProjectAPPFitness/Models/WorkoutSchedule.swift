import Foundation
import FirebaseFirestore

struct WorkoutScheduleEntry: Codable, Identifiable {
    var id: UUID
    var date: Date
    var title: String
    var exercises: [String]
    var durationMinutes: Int
    var isCompleted: Bool
    var completedSessionId: UUID?
    var colorTag: String
    var notes: String
    var completedExercises: [String]

    init(
        id: UUID = UUID(),
        date: Date,
        title: String,
        exercises: [String],
        durationMinutes: Int,
        isCompleted: Bool = false,
        completedSessionId: UUID? = nil,
        colorTag: String = "green",
        notes: String = "",
        completedExercises: [String] = []
    ) {
        self.id = id
        self.date = date
        self.title = title
        self.exercises = exercises
        self.durationMinutes = durationMinutes
        self.isCompleted = isCompleted
        self.completedSessionId = completedSessionId
        self.colorTag = colorTag
        self.notes = notes
        self.completedExercises = completedExercises
    }

    enum CodingKeys: String, CodingKey {
        case id, date, title, exercises, durationMinutes
        case isCompleted, completedSessionId, colorTag, notes
        case completedExercises
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id                 = (try? c.decode(UUID.self,     forKey: .id))                 ?? UUID()
        date               = try  c.decode(Date.self,      forKey: .date)
        title              = try  c.decode(String.self,    forKey: .title)
        exercises          = (try? c.decode([String].self, forKey: .exercises))           ?? []
        durationMinutes    = (try? c.decode(Int.self,      forKey: .durationMinutes))     ?? 45
        isCompleted        = (try? c.decode(Bool.self,     forKey: .isCompleted))         ?? false
        completedSessionId = try? c.decodeIfPresent(UUID.self, forKey: .completedSessionId)
        colorTag           = (try? c.decode(String.self,   forKey: .colorTag))            ?? "green"
        notes              = (try? c.decode(String.self,   forKey: .notes))               ?? ""
        completedExercises = (try? c.decodeIfPresent([String].self, forKey: .completedExercises)) ?? []
    }
}

class WorkoutScheduleStore: ObservableObject {
    @Published var entries: [WorkoutScheduleEntry] = []
    private let key = "fitsphere_schedule"
    var firestoreUID: String? = nil
    private let db = Firestore.firestore()

    init() { load() }

    func add(_ entry: WorkoutScheduleEntry) {
        entries.append(entry)
        save()
        syncEntryToFirestore(entry)
    }

    func update(_ entry: WorkoutScheduleEntry) {
        if let i = entries.firstIndex(where: { $0.id == entry.id }) {
            entries[i] = entry
            save()
            syncEntryToFirestore(entry)
        }
    }

    func delete(id: UUID) {
        entries.removeAll { $0.id == id }
        save()
        deleteEntryFromFirestore(id: id)
    }

    func entries(for date: Date) -> [WorkoutScheduleEntry] {
        let cal = Calendar.current
        return entries.filter { cal.isDate($0.date, inSameDayAs: date) }
    }

    func hasEntry(on date: Date) -> Bool {
        !entries(for: date).isEmpty
    }

    func completedDates(in month: Date) -> [Date] {
        let cal = Calendar.current
        return entries
            .filter { $0.isCompleted && cal.isDate($0.date, equalTo: month, toGranularity: .month) }
            .map { $0.date }
    }

    func syncSession(_ session: ExerciseSession) {
        let cal = Calendar.current
        if let i = entries.firstIndex(where: {
            !$0.isCompleted && cal.isDate($0.date, inSameDayAs: session.date)
        }) {
            entries[i].isCompleted = true
            entries[i].completedSessionId = session.id
            save()
            syncEntryToFirestore(entries[i])
        } else {
            let auto = WorkoutScheduleEntry(
                date: session.date,
                title: "\(session.exerciseName.capitalized) Session",
                exercises: [session.exerciseName],
                durationMinutes: max(1, Int(session.durationSeconds / 60)),
                isCompleted: true,
                completedSessionId: session.id,
                colorTag: "green"
            )
            entries.append(auto)
            save()
            syncEntryToFirestore(auto)
        }
    }

    var todayEntries: [WorkoutScheduleEntry] {
        entries(for: Date())
    }

    var todayExerciseNames: [String] {
        todayEntries.flatMap { $0.exercises }
    }

    var hasTodaySchedule: Bool {
        !todayEntries.isEmpty
    }

    var todayScheduleTitle: String {
        todayEntries.first?.title ?? ""
    }

    func toggleExerciseComplete(entryId: UUID, exerciseName: String) {
        guard let i = entries.firstIndex(where: { $0.id == entryId }) else { return }
        if entries[i].completedExercises.contains(exerciseName) {
            entries[i].completedExercises.removeAll { $0 == exerciseName }
            entries[i].isCompleted = false
        } else {
            entries[i].completedExercises.append(exerciseName)
            if Set(entries[i].completedExercises) == Set(entries[i].exercises) {
                entries[i].isCompleted = true
            }
        }
        save()
        syncEntryToFirestore(entries[i])
    }

    func isExerciseCompleted(entryId: UUID, exerciseName: String) -> Bool {
        guard let entry = entries.first(where: { $0.id == entryId }) else { return false }
        return entry.completedExercises.contains(exerciseName)
    }

    func forceSave() { save() }

    // MARK: – Firestore

    private func syncEntryToFirestore(_ entry: WorkoutScheduleEntry) {
        guard let uid = firestoreUID else { return }
        guard
            let data = try? JSONEncoder().encode(entry),
            var dict = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
        else { return }
        dict["updatedAt"] = FieldValue.serverTimestamp()
        db.collection("users").document(uid)
          .collection("schedule").document(entry.id.uuidString)
          .setData(dict, merge: true)
    }

    private func deleteEntryFromFirestore(id: UUID) {
        guard let uid = firestoreUID else { return }
        db.collection("users").document(uid)
          .collection("schedule").document(id.uuidString)
          .delete()
    }

    private func save() {
        if let data = try? JSONEncoder().encode(entries) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }

    private func load() {
        guard let data = UserDefaults.standard.data(forKey: key),
              let decoded = try? JSONDecoder().decode([WorkoutScheduleEntry].self, from: data)
        else { return }
        entries = decoded
    }
}
