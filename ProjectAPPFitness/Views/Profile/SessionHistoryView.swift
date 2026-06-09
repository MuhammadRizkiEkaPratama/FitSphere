import SwiftUI
import Charts

struct SessionHistoryView: View {
    @EnvironmentObject var store: SessionStore

    @State private var selectedFilter: String = "All"

    private let filters = ["All", "Squat", "Push-up", "Lunge", "Plank"]

    // MARK: – Filtered list

    private var filteredSessions: [ExerciseSession] {
        guard selectedFilter != "All" else { return store.sessions }
        let key = filterKey(selectedFilter)
        return store.sessions.filter { $0.exerciseName.lowercased().contains(key) }
    }

    private func filterKey(_ display: String) -> String {
        switch display {
        case "Push-up": return "push"
        case "Squat":   return "squat"
        case "Lunge":   return "lunge"
        case "Plank":   return "plank"
        default:        return display.lowercased()
        }
    }

    // MARK: – Aggregate stats

    private var totalReps: Int {
        filteredSessions.reduce(0) { $0 + $1.repCount }
    }

    private var totalDurationSeconds: Int {
        filteredSessions.reduce(0) { $0 + $1.durationSeconds }
    }

    private var avgFormPct: Int {
        guard !filteredSessions.isEmpty else { return 0 }
        let avg = filteredSessions.reduce(0.0) { $0 + $1.averageFormScore } / Double(filteredSessions.count)
        return Int(avg * 100)
    }

    private var bestGrade: String {
        filteredSessions.min(by: { $0.formGrade < $1.formGrade })?.formGrade ?? "—"
    }

    // MARK: – Trend data (last 10 filtered, oldest→newest for chart)

    private var trendData: [TrendPoint] {
        filteredSessions.prefix(10).reversed().enumerated().map { i, s in
            TrendPoint(index: i, score: s.averageFormScore * 100, grade: s.formGrade)
        }
    }

    // MARK: – Personal bests

    private struct PBEntry: Identifiable {
        let id = UUID()
        let exercise: String
        let maxReps: Int
        let bestGrade: String
        let sessionCount: Int
    }

    private var personalBests: [PBEntry] {
        [("squat", "Squat"), ("pushup", "Push-up"), ("lunge", "Lunge"), ("plank", "Plank")]
            .compactMap { (key, label) in
                let matching = store.sessions.filter { $0.exerciseName.lowercased() == key }
                guard !matching.isEmpty else { return nil }
                let maxReps   = matching.max(by: { $0.repCount < $1.repCount })?.repCount ?? 0
                let bestGrade = matching.min(by: { $0.formGrade < $1.formGrade })?.formGrade ?? "—"
                return PBEntry(exercise: label, maxReps: maxReps, bestGrade: bestGrade,
                               sessionCount: matching.count)
            }
    }

    // MARK: – Body

    var body: some View {
        Group {
            if store.sessions.isEmpty {
                EmptyStateView(
                    icon:     "figure.run",
                    title:    "No sessions yet",
                    subtitle: "Complete a workout to see your history here"
                )
            } else {
                ScrollView {
                    VStack(spacing: 14) {
                        filterBar
                        statsCard
                        if trendData.count >= 2 { trendChartCard }
                        if selectedFilter == "All" && !personalBests.isEmpty {
                            personalBestsCard
                        }
                        sessionListSection
                    }
                    .padding(.horizontal)
                    .padding(.bottom, 24)
                }
            }
        }
        .background(Color.appBackground.ignoresSafeArea())
        .navigationTitle("Session History")
        .navigationBarTitleDisplayMode(.large)
        .onAppear { store.load() }
        .toolbar {
            if !store.sessions.isEmpty {
                EditButton().foregroundStyle(Color.appAccent)
            }
        }
        .preferredColorScheme(.dark)
    }

    // MARK: – Filter bar

    private var filterBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(filters, id: \.self) { f in
                    Button {
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.75)) {
                            selectedFilter = f
                        }
                    } label: {
                        Text(f)
                            .font(.caption.bold())
                            .foregroundStyle(selectedFilter == f ? Color.black : Color.appTextSecondary)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 7)
                            .background(selectedFilter == f ? Color.appAccent : Color.appSurface)
                            .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.vertical, 4)
        }
    }

    // MARK: – Stats card

    private var statsCard: some View {
        HStack(spacing: 0) {
            statPill("\(filteredSessions.count)", "Sessions")
            divider()
            statPill("\(totalReps)", "Reps")
            divider()
            statPill("\(avgFormPct)%", "Avg Form")
            divider()
            statPill(bestGrade, "Best", color: bestGrade.gradeColor)
        }
        .padding(.vertical, 14)
        .background(Color.appSurface)
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }

    private func statPill(_ value: String, _ label: String, color: Color = .appAccent) -> some View {
        VStack(spacing: 3) {
            Text(value)
                .font(.title3.bold())
                .foregroundStyle(color)
            Text(label)
                .font(.caption2)
                .foregroundStyle(Color.appTextSecondary)
        }
        .frame(maxWidth: .infinity)
    }

    private func divider() -> some View {
        Rectangle()
            .fill(Color.appSurfaceUp)
            .frame(width: 1, height: 32)
    }

    // MARK: – Trend chart

    private var trendChartCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Form Score Trend")
                .font(.caption.bold())
                .foregroundStyle(Color.appTextSecondary)
                .textCase(.uppercase)

            Chart(trendData) { pt in
                AreaMark(
                    x: .value("Session", pt.index),
                    y: .value("Score", pt.score)
                )
                .foregroundStyle(
                    LinearGradient(
                        colors: [Color.appAccent.opacity(0.35), Color.appAccent.opacity(0)],
                        startPoint: .top, endPoint: .bottom
                    )
                )
                LineMark(
                    x: .value("Session", pt.index),
                    y: .value("Score", pt.score)
                )
                .foregroundStyle(Color.appAccent)
                .lineStyle(StrokeStyle(lineWidth: 2))
                PointMark(
                    x: .value("Session", pt.index),
                    y: .value("Score", pt.score)
                )
                .foregroundStyle(pt.grade.gradeColor)
                .symbolSize(36)
            }
            .frame(height: 80)
            .chartYScale(domain: 0...100)
            .chartYAxis(.hidden)
            .chartXAxis(.hidden)

            Text("Last \(trendData.count) sessions · each dot = grade color")
                .font(.caption2)
                .foregroundStyle(Color.appTextMuted)
        }
        .padding(14)
        .background(Color.appSurface)
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }

    // MARK: – Personal bests

    private var personalBestsCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Personal Bests")
                .font(.caption.bold())
                .foregroundStyle(Color.appTextSecondary)
                .textCase(.uppercase)

            ForEach(personalBests) { pb in
                HStack {
                    Text(pb.exercise)
                        .font(.subheadline)
                        .foregroundStyle(Color.white)
                    Spacer()
                    HStack(spacing: 12) {
                        Label("\(pb.maxReps) reps", systemImage: "trophy.fill")
                            .font(.caption)
                            .foregroundStyle(Color(hex: "#F59E0B"))
                        Text(pb.bestGrade)
                            .font(.caption.bold())
                            .foregroundStyle(.white)
                            .frame(width: 22, height: 22)
                            .background(pb.bestGrade.gradeColor)
                            .clipShape(RoundedRectangle(cornerRadius: 5))
                        Text("\(pb.sessionCount)×")
                            .font(.caption2)
                            .foregroundStyle(Color.appTextMuted)
                    }
                }
            }
        }
        .padding(14)
        .background(Color.appSurface)
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }

    // MARK: – Session list

    private var sessionListSection: some View {
        LazyVStack(spacing: 8) {
            Text(selectedFilter == "All"
                 ? "All \(filteredSessions.count) Sessions"
                 : "\(filteredSessions.count) \(selectedFilter) Sessions")
                .font(.caption.bold())
                .foregroundStyle(Color.appTextSecondary)
                .textCase(.uppercase)
                .frame(maxWidth: .infinity, alignment: .leading)

            if filteredSessions.isEmpty {
                Text("No \(selectedFilter) sessions recorded yet.")
                    .font(.subheadline)
                    .foregroundStyle(Color.appTextMuted)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.vertical, 20)
            } else {
                ForEach(filteredSessions) { session in
                    SessionRow(session: session)
                        .background(Color.appSurface)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                        .contextMenu {
                            Button(role: .destructive) {
                                if let idx = store.sessions.firstIndex(where: { $0.id == session.id }) {
                                    store.delete(at: IndexSet([idx]))
                                }
                            } label: {
                                Label("Delete", systemImage: "trash")
                            }
                        }
                }
            }
        }
    }
}

// MARK: – Supporting types

private struct TrendPoint: Identifiable {
    let id   = UUID()
    let index: Int
    let score: Double
    let grade: String
}

// MARK: – Session row

private struct SessionRow: View {
    let session: ExerciseSession

    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(session.exerciseName.capitalized)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(Color.white)
                Text(session.date.formatted(date: .abbreviated, time: .shortened))
                    .font(.caption)
                    .foregroundStyle(Color.appTextSecondary)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 4) {
                HStack(spacing: 8) {
                    Text("\(session.repCount) reps")
                        .font(.caption)
                        .foregroundStyle(Color.appTextSecondary)
                    Text(session.formGrade)
                        .font(.caption.bold())
                        .foregroundStyle(.white)
                        .frame(width: 22, height: 22)
                        .background(session.formGrade.gradeColor)
                        .clipShape(RoundedRectangle(cornerRadius: 5))
                }
                Text(session.durationFormatted)
                    .font(.caption2)
                    .foregroundStyle(Color.appTextMuted)
            }
        }
        .padding(12)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(session.exerciseName), \(session.repCount) reps, grade \(session.formGrade)")
    }
}
