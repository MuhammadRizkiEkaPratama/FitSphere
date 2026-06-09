import Foundation
import FirebaseFirestore

struct ExerciseSession: Codable, Identifiable {
    var id               = UUID()
    var date:              Date
    var exerciseName:      String
    var repCount:          Int
    var durationSeconds:   Int
    var averageFormScore:  Double
    var peakConfidence:    Double
    var notes:             String?
}

extension ExerciseSession {
    var formGrade: String {
        switch averageFormScore {
        case 0.9...:      return "A"
        case 0.75..<0.9: return "B"
        case 0.6..<0.75: return "C"
        default:          return "D"
        }
    }

    var durationFormatted: String {
        "\(durationSeconds / 60)m \(durationSeconds % 60)s"
    }
}

class SessionStore: ObservableObject {
    @Published var sessions: [ExerciseSession] = []

    private let storageKey = "fitsphere_sessions"
    var firestoreUID: String? = nil
    private let db = Firestore.firestore()

    func load() {
        guard
            let data    = UserDefaults.standard.data(forKey: storageKey),
            let decoded = try? JSONDecoder().decode([ExerciseSession].self, from: data)
        else { return }
        sessions = decoded
    }

    func save(_ session: ExerciseSession) {
        sessions.insert(session, at: 0)
        persist()
        syncSessionToFirestore(session)
    }

    func delete(at offsets: IndexSet) {
        let toDelete = offsets.map { sessions[$0].id.uuidString }
        sessions.remove(atOffsets: offsets)
        persist()
        guard let uid = firestoreUID else { return }
        for idStr in toDelete {
            db.collection("users").document(uid)
              .collection("sessions").document(idStr)
              .delete()
        }
    }

    func syncSessionToFirestore(_ session: ExerciseSession) {
        guard let uid = firestoreUID else { return }
        let data: [String: Any] = [
            "id":               session.id.uuidString,
            "exerciseName":     session.exerciseName,
            "repCount":         session.repCount,
            "durationSeconds":  session.durationSeconds,
            "averageFormScore": session.averageFormScore,
            "peakConfidence":   session.peakConfidence,
            "date":             session.date,
            "notes":            session.notes ?? "",
            "formGrade":        session.formGrade
        ]
        db.collection("users").document(uid)
          .collection("sessions").document(session.id.uuidString)
          .setData(data, merge: true)
    }

    private func persist() {
        if let data = try? JSONEncoder().encode(sessions) {
            UserDefaults.standard.set(data, forKey: storageKey)
        }
    }
}
