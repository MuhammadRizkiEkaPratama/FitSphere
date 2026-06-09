import SwiftUI

struct AIRecommendationSheet: View {
    @EnvironmentObject var scheduleStore: WorkoutScheduleStore
    @EnvironmentObject var userProfile:  UserProfile
    @Environment(\.dismiss) private var dismiss

    @State private var recommendations: [WorkoutScheduleEntry] = []
    @State private var isLoading = true
    @State private var errorMessage: String? = nil

    var body: some View {
        NavigationStack {
            Group {
                if isLoading {
                    loadingView
                } else if let error = errorMessage {
                    errorView(message: error)
                } else {
                    recommendationList
                }
            }
            .background(Color.appBackground.ignoresSafeArea())
            .navigationTitle("AI Recommendations")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Cancel") { dismiss() }
                        .foregroundStyle(Color.appAccent)
                }
                ToolbarItem(placement: .navigationBarLeading) {
                    Button {
                        Task { await loadRecommendations() }
                    } label: {
                        Image(systemName: "arrow.clockwise")
                            .foregroundStyle(Color.appAccent)
                    }
                    .disabled(isLoading)
                }
            }
            .preferredColorScheme(.dark)
            .task { await loadRecommendations() }
        }
    }

    // MARK: – Loading

    private var loadingView: some View {
        VStack(spacing: 16) {
            Spacer()
            ProgressView()
                .scaleEffect(1.5)
                .tint(Color.appAccent)
            Text("AI is creating your personalized\nworkout recommendations...")
                .font(.subheadline)
                .foregroundStyle(Color.appTextSecondary)
                .multilineTextAlignment(.center)
            Spacer()
        }
    }

    // MARK: – Error

    private func errorView(message: String) -> some View {
        VStack(spacing: 16) {
            Spacer()
            Image(systemName: "wifi.exclamationmark")
                .font(.system(size: 44))
                .foregroundStyle(Color.appTextSecondary)
            Text("Could not load recommendations")
                .font(.headline)
                .foregroundStyle(Color.white)
            Text(message)
                .font(.caption)
                .foregroundStyle(Color.appTextSecondary)
                .multilineTextAlignment(.center)
            Button("Try Again") {
                Task { await loadRecommendations() }
            }
            .font(.subheadline.bold())
            .foregroundStyle(Color.white)
            .padding(.horizontal, 24)
            .padding(.vertical, 10)
            .background(Color.appAccent)
            .clipShape(RoundedRectangle(cornerRadius: 10))
            Spacer()
        }
        .padding()
    }

    // MARK: – List

    private var recommendationList: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HStack(spacing: 10) {
                    Image(systemName: "sparkles")
                        .foregroundStyle(Color.appAccent)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Personalized for \(userProfile.name.isEmpty ? "You" : userProfile.name)")
                            .font(.subheadline.bold())
                            .foregroundStyle(Color.white)
                        Text("Based on your \(userProfile.fitnessGoal.replacing("_", with: " ")) goal · \(userProfile.fitnessLevel)")
                            .font(.caption)
                            .foregroundStyle(Color.appTextSecondary)
                    }
                }
                .padding(12)
                .background(Color.appSurface)
                .clipShape(RoundedRectangle(cornerRadius: 12))

                Text("Choose one to add to today:")
                    .font(.caption.bold())
                    .foregroundStyle(Color.appTextSecondary)
                    .textCase(.uppercase)

                ForEach(recommendations) { entry in
                    AIRecommendationCard(entry: entry) {
                        scheduleStore.add(entry)
                        dismiss()
                    }
                }
            }
            .padding()
        }
    }

    // MARK: – Network

    private func loadRecommendations() async {
        isLoading = true
        errorMessage = nil

        let prompt = """
        Generate 3 different workout options for today based on this user profile:
        - Name: \(userProfile.name)
        - Goal: \(userProfile.fitnessGoal)
        - Fitness level: \(userProfile.fitnessLevel)
        - Age: \(userProfile.age)
        - Weight: \(userProfile.weightKg) kg

        Return ONLY valid JSON array with exactly 3 workout options, no other text:
        [
          {
            "title": "workout name",
            "exercises": ["exercise1", "exercise2", "exercise3", "exercise4", "exercise5"],
            "durationMinutes": 45,
            "colorTag": "green",
            "notes": "brief description why this workout suits the user"
          }
        ]
        colorTag must be one of: green, blue, orange, purple.
        exercises list should have 4-6 exercises from real gym exercises.
        """

        do {
            let groq = GroqService()
            let raw = try await groq.sendRawMessage(prompt: prompt)
            let cleaned = raw
                .replacingOccurrences(of: "```json", with: "")
                .replacingOccurrences(of: "```", with: "")
                .trimmingCharacters(in: .whitespacesAndNewlines)

            guard let data = cleaned.data(using: .utf8) else {
                throw NSError(domain: "Parse", code: 0,
                              userInfo: [NSLocalizedDescriptionKey: "Could not parse AI response."])
            }
            let decoded = try JSONDecoder().decode([AIWorkoutOption].self, from: data)
            let defaultTime = Calendar.current.date(
                bySettingHour: 7, minute: 0, second: 0, of: Date()
            ) ?? Date()

            recommendations = decoded.map { option in
                WorkoutScheduleEntry(
                    date: defaultTime,
                    title: option.title,
                    exercises: option.exercises,
                    durationMinutes: option.durationMinutes,
                    colorTag: option.colorTag,
                    notes: option.notes
                )
            }
        } catch {
            errorMessage = error.localizedDescription
        }
        isLoading = false
    }
}

// MARK: – Private models

private struct AIWorkoutOption: Codable {
    let title: String
    let exercises: [String]
    let durationMinutes: Int
    let colorTag: String
    let notes: String
}

// MARK: – Card

private struct AIRecommendationCard: View {
    let entry: WorkoutScheduleEntry
    var onAdd: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                RoundedRectangle(cornerRadius: 3)
                    .fill(Color.fromTag(entry.colorTag))
                    .frame(width: 4, height: 44)
                VStack(alignment: .leading, spacing: 4) {
                    Text(entry.title)
                        .font(.subheadline.bold())
                        .foregroundStyle(Color.white)
                    Label("\(entry.durationMinutes) min", systemImage: "clock")
                        .font(.caption)
                        .foregroundStyle(Color.appTextSecondary)
                }
                Spacer()
            }

            if !entry.notes.isEmpty {
                Text(entry.notes)
                    .font(.caption)
                    .foregroundStyle(Color.appTextSecondary)
                    .italic()
            }

            Text(entry.exercises.prefix(4).joined(separator: " · ")
                 + (entry.exercises.count > 4 ? " +\(entry.exercises.count - 4)" : ""))
                .font(.caption2)
                .foregroundStyle(Color.appTextMuted)

            Button(action: onAdd) {
                Label("Add to Today", systemImage: "calendar.badge.plus")
                    .font(.subheadline.bold())
                    .foregroundStyle(Color.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(Color.appAccent)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
            }
            .buttonStyle(.plain)
        }
        .padding(14)
        .background(Color.appSurface)
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }
}
