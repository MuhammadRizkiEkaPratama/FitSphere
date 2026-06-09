import SwiftUI
import Combine

class CameraViewModel: ObservableObject {

    @Published var sessionActive       = false
    @Published var sessionStartTime:     Date?     = nil
    @Published var elapsedSeconds        = 0
    @Published var formScores:           [Double]  = []
    @Published var currentSession:       ExerciseSession? = nil
    @Published var showSessionSummary    = false

    let classifier = ExerciseClassifierService()
    var onSessionCompleted: ((ExerciseSession) -> Void)? = nil

    private let healthKit     = HealthKitService()
    private var timer:          Timer?              = nil
    private var cancellables    = Set<AnyCancellable>()

    init() {
        // Forward classifier changes so views that observe CameraViewModel re-render
        classifier.objectWillChange
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in self?.objectWillChange.send() }
            .store(in: &cancellables)
    }

    // MARK: – Computed

    var averageFormScore: Double {
        guard !formScores.isEmpty else { return 0 }
        return formScores.reduce(0, +) / Double(formScores.count)
    }

    var elapsedFormatted: String {
        "\(elapsedSeconds / 60):\(String(format: "%02d", elapsedSeconds % 60))"
    }

    // MARK: – Session control

    func startSession(exercise: String) {
        sessionActive     = true
        sessionStartTime  = Date.now
        elapsedSeconds    = 0
        formScores        = []
        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            self?.elapsedSeconds += 1
        }
    }

    func endSession(exercise: String, repCount: Int) {
        let end   = Date.now
        let start = sessionStartTime ?? end.addingTimeInterval(-TimeInterval(elapsedSeconds))
        let estimatedCalories = Double(elapsedSeconds) / 60.0 * 5.0

        timer?.invalidate()
        timer         = nil
        sessionActive = false
        let session   = ExerciseSession(
            date:             end,
            exerciseName:     exercise,
            repCount:         repCount,
            durationSeconds:  elapsedSeconds,
            averageFormScore: averageFormScore,
            peakConfidence:   classifier.confidence
        )
        currentSession      = session
        showSessionSummary  = true
        onSessionCompleted?(session)

        Task {
            await healthKit.saveWorkout(exercise: exercise, start: start, end: end,
                                        calories: estimatedCalories)
        }
    }

    func recordFormScore(_ confidence: Double) {
        if sessionActive { formScores.append(confidence) }
    }

    func invalidateTimer() {
        timer?.invalidate()
        timer = nil
    }
}
