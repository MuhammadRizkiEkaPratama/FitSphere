import SwiftUI
import Charts

struct DashboardView: View {
    @Binding var selectedTab: Int
    @EnvironmentObject var userProfile: UserProfile
    @StateObject private var viewModel = DashboardViewModel()
    @EnvironmentObject var sessionStore:  SessionStore
    @EnvironmentObject var scheduleStore: WorkoutScheduleStore
    @StateObject private var workoutVM = WorkoutViewModel()

    @State private var showCalorieSheet      = false
    @State private var showEnergySheet       = false
    @State private var showVitalsSheet       = false
    @State private var showEditGoalSheet     = false
    @State private var showFitnessLevelSheet = false

    private var dateString: String {
        Date.now.formatted(date: .long, time: .omitted)
    }

    var body: some View {
        NavigationStack {
            Group {
                if viewModel.isLoading {
                    ProgressView()
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .background(Color.appBackground)
                } else {
                    mainContent
                }
            }
            .background(Color.appBackground.ignoresSafeArea())
            .navigationTitle("Dashboard")
            .navigationBarTitleDisplayMode(.large)
        }
        .task {
            await viewModel.loadData(calGoal: userProfile.dailyCalorieGoal)
            sessionStore.load()
            workoutVM.loadCachedPlan()
        }
        .sheet(isPresented: $showCalorieSheet) {
            CalorieBreakdownSheet(
                active: viewModel.healthKit.todayActiveEnergy,
                basal:  viewModel.healthKit.todayBasalEnergy,
                goal:   userProfile.dailyCalorieGoal
            )
            .presentationDetents([.medium, .large])
            .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showEnergySheet) {
            EnergyStatsSheet(
                active: viewModel.healthKit.todayActiveEnergy,
                basal:  viewModel.healthKit.todayBasalEnergy,
                steps:  viewModel.healthKit.todaySteps
            )
            .presentationDetents([.medium, .large])
            .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showEditGoalSheet) {
            EditCalorieGoalSheet()
                .environmentObject(userProfile)
                .presentationDetents([.medium])
                .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showFitnessLevelSheet) {
            FitnessLevelSheet()
                .environmentObject(userProfile)
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showVitalsSheet) {
            VitalsSheet(
                heartRate:  viewModel.todayHeartRate,
                sleepHours: viewModel.todaySleepHours
            )
            .presentationDetents([.medium, .large])
            .presentationDragIndicator(.visible)
        }
    }

    private var mainContent: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                topCardsSection
                bottomCardsSection
            }
            .padding(.bottom, 24)
        }
    }

    @ViewBuilder private var topCardsSection: some View {
        // Header
        VStack(alignment: .leading, spacing: 4) {
            Text("\(viewModel.greetingText), \(userProfile.name.isEmpty ? "there" : userProfile.name) 👋")
                .font(.title2)
                .fontWeight(.semibold)
                .foregroundStyle(Color.white)
            Text(dateString)
                .font(.subheadline)
                .foregroundStyle(Color.appTextSecondary)
        }
        .padding(.horizontal)
        .padding(.top, 8)

        // Error banner
        if let msg = viewModel.errorMessage {
            HStack(spacing: 8) {
                Image(systemName: "exclamationmark.triangle.fill")
                Text(msg).font(.subheadline)
                Spacer()
            }
            .foregroundStyle(Color.black)
            .padding()
            .background(Color.appWarning)
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .padding(.horizontal)
        }

        // Calorie Goal Card
        Button { showCalorieSheet = true } label: {
            VStack(spacing: 12) {
                Text("TODAY'S GOAL")
                    .font(.caption)
                    .fontWeight(.medium)
                    .foregroundStyle(Color.appTextSecondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                CalorieRingView(
                    progress: viewModel.calorieProgress,
                    burned: viewModel.healthKit.todayActiveEnergy,
                    goal: userProfile.dailyCalorieGoal,
                    ringColor: viewModel.progressColor
                )
                .frame(maxWidth: .infinity)
                .accessibilityLabel("\(Int(viewModel.healthKit.todayActiveEnergy)) of \(userProfile.dailyCalorieGoal) kilocalories burned today")
                Text("\(Int(viewModel.healthKit.todayActiveEnergy)) / \(userProfile.dailyCalorieGoal) kcal")
                    .font(.subheadline)
                    .foregroundStyle(Color.white)
                    .frame(maxWidth: .infinity, alignment: .center)
            }
            .padding(16)
            .background(Color.appSurface)
            .clipShape(RoundedRectangle(cornerRadius: 16))
        }
        .buttonStyle(PressableButtonStyle())
        .padding(.horizontal)

        // Energy + Steps stats
        Button { showEnergySheet = true } label: {
            ActiveEnergyCard(
                activeEnergy: viewModel.healthKit.todayActiveEnergy,
                basalEnergy:  viewModel.healthKit.todayBasalEnergy,
                steps:        viewModel.healthKit.todaySteps
            )
        }
        .buttonStyle(PressableButtonStyle())
        .padding(.horizontal)

        // Heart Rate + Sleep card
        Button { showVitalsSheet = true } label: {
            HStack(spacing: 0) {
                VitalStatItem(
                    icon:  "heart.fill",
                    value: viewModel.todayHeartRate > 0
                        ? "\(Int(viewModel.todayHeartRate)) bpm"
                        : "--",
                    label: "Heart Rate",
                    color: Color(hex: "#EF4444")
                )
                Rectangle()
                    .fill(Color.appSurfaceUp)
                    .frame(width: 1, height: 36)
                VitalStatItem(
                    icon:  "moon.fill",
                    value: viewModel.todaySleepHours > 0
                        ? String(format: "%.1fh", viewModel.todaySleepHours)
                        : "--",
                    label: "Sleep",
                    color: Color(hex: "#3B82F6")
                )
            }
            .padding(.vertical, 14)
            .background(Color.appSurface)
            .clipShape(RoundedRectangle(cornerRadius: 16))
        }
        .buttonStyle(PressableButtonStyle())
        .padding(.horizontal)

        // Quick Stats row
        HStack(spacing: 12) {
            Button { showEditGoalSheet = true } label: {
                QuickStatCard(
                    title:      "Calorie Goal",
                    value:      "\(userProfile.dailyCalorieGoal) kcal",
                    valueColor: .appAccent
                )
            }
            .buttonStyle(PressableButtonStyle())

            Button { showFitnessLevelSheet = true } label: {
                QuickStatCard(
                    title:      "Fitness Level",
                    value:      userProfile.fitnessLevel.capitalized,
                    valueColor: .appTextSecondary
                )
            }
            .buttonStyle(PressableButtonStyle())
        }
        .padding(.horizontal)
    }

    @ViewBuilder private var bottomCardsSection: some View {
        // Body Stats card
        bodyStatsCard

        // Recent Session card
        if let last = sessionStore.sessions.first {
            recentSessionCard(last)
        }

        // Today's Workout preview card
        Button { selectedTab = 1 } label: {
            todaysWorkoutCardContent
        }       
        .buttonStyle(PressableButtonStyle())
        .padding(.horizontal)

        // Workout Progress summary
        workoutProgressCard

        // Weekly stats
        weeklyStatsRow
    }

    // MARK: – Recent Session Card

    private func recentSessionCard(_ session: ExerciseSession) -> some View {
        NavigationLink(destination: SessionHistoryView()) {
            VStack(alignment: .leading, spacing: 10) {
                Text("RECENT SESSION")
                    .font(.caption)
                    .fontWeight(.medium)
                    .foregroundStyle(Color.appTextSecondary)

                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(session.exerciseName.capitalized)
                            .font(.headline)
                            .foregroundStyle(Color.white)
                        Text(session.date.formatted(date: .abbreviated, time: .shortened))
                            .font(.caption)
                            .foregroundStyle(Color.appTextSecondary)
                    }
                    Spacer()
                    VStack(alignment: .trailing, spacing: 4) {
                        Text(session.formGrade)
                            .font(.title2.bold())
                            .foregroundStyle(session.formGrade.gradeColor)
                        Text("Grade")
                            .font(.caption2)
                            .foregroundStyle(Color.appTextMuted)
                    }
                }

                HStack(spacing: 16) {
                    Label("\(session.repCount) reps", systemImage: "repeat")
                    Label(session.durationFormatted, systemImage: "clock")
                }
                .font(.caption)
                .foregroundStyle(Color.appTextSecondary)

                Text("View History →")
                    .font(.caption.bold())
                    .foregroundStyle(Color.appAccent)
            }
            .fitSphereCard()
        }
        .buttonStyle(PressableButtonStyle())
        .padding(.horizontal)
    }

    // MARK: – Today's Workout Card (label content only — wrapped in Button above)

    private var todaysWorkoutCardContent: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("TODAY'S WORKOUT")
                .font(.caption)
                .fontWeight(.medium)
                .foregroundStyle(Color.appTextSecondary)

            if let plan = workoutVM.workoutPlan {
                ForEach(plan.exercises.prefix(2)) { exercise in
                    HStack {
                        Image(systemName: "checkmark.circle")
                            .foregroundStyle(Color.appAccentMuted)
                        Text(exercise.name)
                            .font(.subheadline)
                            .foregroundStyle(Color.appTextPrimary)
                        Spacer()
                        Text("\(exercise.sets)×\(exercise.reps)")
                            .font(.caption)
                            .foregroundStyle(Color.appTextSecondary)
                    }
                }
                HStack {
                    Spacer()
                    Text("Get Full Plan →")
                        .font(.caption.bold())
                        .foregroundStyle(Color.appAccent)
                }
            } else {
                Text("Tap Workout tab to generate your plan")
                    .font(.subheadline)
                    .foregroundStyle(Color.appTextMuted)
            }
        }
        .fitSphereCard()
    }

    // MARK: – Weekly Stats Row

    @ViewBuilder private var weeklyStatsRow: some View {
        let calendar = Calendar.current
        let now = Date.now
        let weekSessions = sessionStore.sessions.filter {
            calendar.isDate($0.date, equalTo: now, toGranularity: .weekOfYear)
        }
        let bestGrade = weekSessions.min(by: { $0.formGrade < $1.formGrade })?.formGrade ?? "--"
        let totalReps = weekSessions.reduce(0) { $0 + $1.repCount }

        Button { selectedTab = 3 } label: {
            HStack(spacing: 12) {
                WeeklyStatCard(title: "Sessions",   value: "\(weekSessions.count)")
                WeeklyStatCard(title: "Best Grade", value: bestGrade, valueColor: bestGrade.gradeColor)
                WeeklyStatCard(title: "Total Reps", value: "\(totalReps)")
            }
        }
        .buttonStyle(PressableButtonStyle())
        .padding(.horizontal)
    }
    // semangat ya!!
    // MARK: – Body Stats Card

    @ViewBuilder private var bodyStatsCard: some View {
        let bmi = userProfile.bmi
        let tdee = userProfile.tdee

        VStack(alignment: .leading, spacing: 12) {
            Text("BODY STATS")
                .font(.caption)
                .fontWeight(.medium)
                .foregroundStyle(Color.appTextSecondary)

            HStack(spacing: 0) {
                // BMI
                VStack(spacing: 4) {
                    Text(bmi > 0 ? String(format: "%.1f", bmi) : "--")
                        .font(.title3.bold())
                        .foregroundStyle(bmi > 0 ? userProfile.bmiColor : Color.appTextMuted)
                    Text("BMI")
                        .font(.caption2)
                        .foregroundStyle(Color.appTextSecondary)
                    if bmi > 0 {
                        Text(userProfile.bmiCategory)
                            .font(.caption2.bold())
                            .foregroundStyle(userProfile.bmiColor)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(userProfile.bmiColor.opacity(0.15))
                            .clipShape(Capsule())
                    }
                }
                .frame(maxWidth: .infinity)

                Rectangle().fill(Color.appSurfaceUp).frame(width: 1, height: 44)

                // Weight progress
                VStack(spacing: 4) {
                    Text(String(format: "%.1f kg", userProfile.weightKg))
                        .font(.title3.bold())
                        .foregroundStyle(Color.white)
                    Text("Current")
                        .font(.caption2)
                        .foregroundStyle(Color.appTextSecondary)
                    if userProfile.targetWeightKg > 0 {
                        let diff = userProfile.weightToGoal
                        Text(diff == 0 ? "At goal! 🎯" :
                             diff > 0 ? String(format: "%.1f to lose", diff) :
                             String(format: "%.1f to gain", abs(diff)))
                            .font(.caption2.bold())
                            .foregroundStyle(diff == 0 ? Color.appAccent :
                                             diff > 0 ? Color.appWarning : Color.appAccent)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background((diff == 0 ? Color.appAccent : Color.appWarning).opacity(0.15))
                            .clipShape(Capsule())
                    }
                }
                .frame(maxWidth: .infinity)

                Rectangle().fill(Color.appSurfaceUp).frame(width: 1, height: 44)

                // TDEE
                VStack(spacing: 4) {
                    Text(tdee > 0 ? "\(tdee)" : "--")
                        .font(.title3.bold())
                        .foregroundStyle(Color(hex: "#3B82F6"))
                    Text("TDEE")
                        .font(.caption2)
                        .foregroundStyle(Color.appTextSecondary)
                    Text("kcal/day")
                        .font(.caption2)
                        .foregroundStyle(Color.appTextMuted)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Color(hex: "#3B82F6").opacity(0.12))
                        .clipShape(Capsule())
                }
                .frame(maxWidth: .infinity)
            }
        }
        .padding(16)
        .background(Color.appSurface)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .padding(.horizontal)
    }

    // MARK: – Progress analytics

    private var weekCompletedCount: Int {
        let cal = Calendar.current
        let now = Date()
        let weekStart = cal.dateInterval(of: .weekOfYear, for: now)?.start ?? now
        return scheduleStore.entries.filter {
            $0.isCompleted && $0.date >= weekStart && $0.date <= now
        }.count
    }

    private var monthCompletedCount: Int {
        let cal = Calendar.current
        let now = Date()
        return scheduleStore.entries.filter {
            $0.isCompleted && cal.isDate($0.date, equalTo: now, toGranularity: .month)
        }.count
    }

    private var currentStreak: Int {
        let cal = Calendar.current
        var streak    = 0
        var checkDate = Date()
        while true {
            let hasCompleted = scheduleStore.entries.contains {
                $0.isCompleted && cal.isDate($0.date, inSameDayAs: checkDate)
            }
            if hasCompleted {
                streak   += 1
                checkDate = cal.date(byAdding: .day, value: -1, to: checkDate) ?? checkDate
            } else { break }
        }
        return streak
    }

    private var last7DaysData: [SparkPoint] {
        let cal = Calendar.current
        return (0..<7).reversed().map { offset in
            let date  = cal.date(byAdding: .day, value: -offset, to: Date()) ?? Date()
            let count = scheduleStore.entries.filter {
                $0.isCompleted && cal.isDate($0.date, inSameDayAs: date)
            }.count
            let label = cal.weekdaySymbols[cal.component(.weekday, from: date) - 1]
            let abbr  = String(label.prefix(3))
            return SparkPoint(id: abbr, day: abbr, count: count)
        }
    }

    private var workoutProgressCard: some View {
        Button { selectedTab = 4 } label: {
            VStack(alignment: .leading, spacing: 14) {
                Text("WORKOUT PROGRESS")
                    .font(.caption.bold())
                    .foregroundStyle(Color.appTextSecondary)
                    .textCase(.uppercase)
                    .tracking(0.5)

                HStack(spacing: 0) {
                    ProgressStatItem(value: "\(weekCompletedCount)",  label: "This Week")
                    Divider().background(Color.appSurfaceUp).frame(height: 32)
                    ProgressStatItem(value: "\(monthCompletedCount)", label: "This Month")
                    Divider().background(Color.appSurfaceUp).frame(height: 32)
                    ProgressStatItem(value: "\(currentStreak)🔥",     label: "Day Streak")
                }

                Chart(last7DaysData) { item in
                    BarMark(
                        x: .value("Day",      item.day),
                        y: .value("Workouts", item.count)
                    )
                    .foregroundStyle(item.count > 0 ? Color.appAccent : Color.appSurfaceUp)
                    .cornerRadius(4)
                }
                .frame(height: 60)
                .chartYAxis(.hidden)
                .chartXAxis {
                    AxisMarks(values: .automatic) { _ in
                        AxisValueLabel()
                            .foregroundStyle(Color.appTextSecondary)
                            .font(.caption2)
                    }
                }

                HStack {
                    Spacer()
                    Text("View Full Progress →")
                        .font(.caption.bold())
                        .foregroundStyle(Color.appAccent)
                }
            }
            .fitSphereCard()
        }
        .buttonStyle(PressableButtonStyle())
        .padding(.horizontal)
    }
}

// MARK: – Sub-views

private struct QuickStatCard: View {
    let title: String
    let value: String
    let valueColor: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.caption)
                .foregroundStyle(Color.appTextSecondary)
            Text(value)
                .font(.subheadline.bold())
                .foregroundStyle(valueColor)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(Color.appSurface)
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}

private struct WeeklyStatCard: View {
    let title: String
    let value: String
    var valueColor: Color = .appAccent

    var body: some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.title3.bold())
                .foregroundStyle(valueColor)
            Text(title)
                .font(.caption2)
                .foregroundStyle(Color.appTextSecondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .background(Color.appSurface)
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}

private struct SparkPoint: Identifiable {
    let id:    String
    let day:   String
    let count: Int
}

private struct ProgressStatItem: View {
    let value: String
    let label: String

    var body: some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.headline.bold())
                .foregroundStyle(Color.white)
            Text(label)
                .font(.caption2)
                .foregroundStyle(Color.appTextSecondary)
        }
        .frame(maxWidth: .infinity)
    }
}

// MARK: – Dashboard Sheets

private struct CalorieBreakdownSheet: View {
    let active: Double
    let basal: Double
    let goal: Int

    private var remaining: Double { max(0, Double(goal) - active) }
    private var progress: Double  { min(1, active / max(1, Double(goal))) }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text("Today's Calories")
                    .font(.title2.bold())
                    .foregroundStyle(Color.white)
                    .padding(.top, 8)

                calorieRow("Active Energy", value: active,
                           note: "Calories burned through movement",
                           color: Color.appAccent)
                calorieRow("Resting Energy", value: basal,
                           note: "Calories your body burns at rest",
                           color: Color(hex: "#3B82F6"))

                Divider().background(Color.appSurfaceUp)

                calorieRow("Total Burned", value: active + basal, note: nil, color: .white)
                calorieRow("Daily Goal",   value: Double(goal),   note: nil, color: .appTextSecondary)

                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Remaining Active")
                            .font(.subheadline)
                            .foregroundStyle(Color.appTextSecondary)
                        Text(remaining == 0 ? "Goal reached!" : "\(Int(remaining)) kcal to go")
                            .font(.caption)
                            .foregroundStyle(Color.appTextMuted)
                    }
                    Spacer()
                    Text(remaining == 0 ? "✓" : "\(Int(remaining))")
                        .font(.headline.bold())
                        .foregroundStyle(remaining == 0 ? Color.appAccent : Color.appWarning)
                }
                .padding(12)
                .background(Color.appSurface)
                .clipShape(RoundedRectangle(cornerRadius: 10))

                VStack(alignment: .leading, spacing: 6) {
                    Text("Progress toward active goal")
                        .font(.caption)
                        .foregroundStyle(Color.appTextSecondary)
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            RoundedRectangle(cornerRadius: 4)
                                .fill(Color.appSurfaceUp)
                                .frame(height: 8)
                            RoundedRectangle(cornerRadius: 4)
                                .fill(Color.appAccent)
                                .frame(width: geo.size.width * CGFloat(progress), height: 8)
                                .animation(.easeOut(duration: 0.8), value: progress)
                        }
                    }
                    .frame(height: 8)
                    Text("\(Int(progress * 100))% of goal")
                        .font(.caption2)
                        .foregroundStyle(Color.appTextMuted)
                }

                let msg: String = {
                    if progress >= 1   { return "Amazing — you've hit your goal today!" }
                    if progress >= 0.75 { return "Almost there. Keep pushing!" }
                    if progress >= 0.5  { return "Halfway there. Great work so far!" }
                    return "Every rep counts. You've got this!"
                }()
                Text(msg)
                    .font(.subheadline.italic())
                    .foregroundStyle(Color.appTextSecondary)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 4)
            }
            .padding(20)
        }
        .background(Color.appBackground.ignoresSafeArea())
        .preferredColorScheme(.dark)
    }

    private func calorieRow(_ label: String, value: Double, note: String?, color: Color) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(label).font(.subheadline).foregroundStyle(Color.appTextSecondary)
                if let note { Text(note).font(.caption).foregroundStyle(Color.appTextMuted) }
            }
            Spacer()
            Text("\(Int(value)) kcal").font(.headline.bold()).foregroundStyle(color)
        }
        .padding(12)
        .background(Color.appSurface)
        .clipShape(RoundedRectangle(cornerRadius: 10))
    }
}

private struct EnergyStatsSheet: View {
    let active: Double
    let basal: Double
    let steps: Int
    private let stepGoal = 10_000

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text("Today's Stats")
                    .font(.title2.bold())
                    .foregroundStyle(Color.white)
                    .padding(.top, 8)

                statRow(icon: "flame.fill", title: "Active Energy",
                        value: "\(Int(active)) kcal",
                        note: "Calories burned through movement and exercise",
                        color: Color.appAccent)

                statRow(icon: "heart.fill", title: "Resting Energy",
                        value: "\(Int(basal)) kcal",
                        note: "Calories your body burns at rest to maintain functions",
                        color: Color(hex: "#3B82F6"))

                VStack(alignment: .leading, spacing: 10) {
                    statRow(icon: "figure.walk", title: "Steps",
                            value: steps.formatted(),
                            note: "Daily goal: \(stepGoal.formatted()) steps",
                            color: Color.appWarning)

                    let stepProgress = min(1.0, Double(steps) / Double(stepGoal))
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            RoundedRectangle(cornerRadius: 4)
                                .fill(Color.appSurfaceUp).frame(height: 6)
                            RoundedRectangle(cornerRadius: 4)
                                .fill(Color.appWarning)
                                .frame(width: geo.size.width * CGFloat(stepProgress), height: 6)
                                .animation(.easeOut(duration: 0.8), value: stepProgress)
                        }
                    }
                    .frame(height: 6)
                    .padding(.horizontal, 14)

                    Text("\(Int(stepProgress * 100))% of step goal")
                        .font(.caption2)
                        .foregroundStyle(Color.appTextMuted)
                        .padding(.horizontal, 14)
                }
            }
            .padding(20)
        }
        .background(Color.appBackground.ignoresSafeArea())
        .preferredColorScheme(.dark)
    }

    private func statRow(icon: String, title: String, value: String, note: String, color: Color) -> some View {
        HStack(spacing: 14) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundStyle(color)
                .frame(width: 32)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.subheadline.bold()).foregroundStyle(Color.white)
                Text(note).font(.caption).foregroundStyle(Color.appTextSecondary)
            }
            Spacer()
            Text(value).font(.headline.bold()).foregroundStyle(color)
        }
        .padding(14)
        .background(Color.appSurface)
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}

private struct EditCalorieGoalSheet: View {
    @EnvironmentObject var userProfile: UserProfile
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            Text("Daily Calorie Goal")
                .font(.title2.bold())
                .foregroundStyle(Color.white)
                .padding(.top, 8)

            VStack(spacing: 4) {
                Text("\(userProfile.dailyCalorieGoal)")
                    .font(.system(size: 52, weight: .bold, design: .rounded))
                    .foregroundStyle(Color.appAccent)
                    .contentTransition(.numericText())
                    .animation(.spring(response: 0.35, dampingFraction: 0.75), value: userProfile.dailyCalorieGoal)
                Text("kcal / day")
                    .font(.subheadline)
                    .foregroundStyle(Color.appTextSecondary)
            }
            .frame(maxWidth: .infinity)

            Stepper(
                "Goal: \(userProfile.dailyCalorieGoal) kcal",
                value: $userProfile.dailyCalorieGoal,
                in: 1200...4000,
                step: 50
            )
            .font(.subheadline)
            .foregroundStyle(Color.appTextSecondary)
            .padding(12)
            .background(Color.appSurface)
            .clipShape(RoundedRectangle(cornerRadius: 12))

            Text("Recommended: 1,500–3,500 kcal/day depending on activity level and goals.")
                .font(.caption)
                .foregroundStyle(Color.appTextMuted)

            Spacer()

            Button("Done") { dismiss() }
                .font(.headline)
                .foregroundStyle(Color.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(Color.appAccent)
                .clipShape(RoundedRectangle(cornerRadius: 12))
        }
        .padding(24)
        .background(Color.appBackground.ignoresSafeArea())
        .preferredColorScheme(.dark)
    }
}

private struct FitnessLevelSheet: View {
    @EnvironmentObject var userProfile: UserProfile
    @Environment(\.dismiss) private var dismiss

    private let levels: [(id: String, desc: String)] = [
        ("beginner",     "New to exercise or returning after a long break"),
        ("intermediate", "Regular exercise 2–4 times per week"),
        ("advanced",     "Consistent training 4+ times per week"),
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            Text("Fitness Level")
                .font(.title2.bold())
                .foregroundStyle(Color.white)
                .padding(.top, 8)

            VStack(spacing: 12) {
                ForEach(levels, id: \.id) { level in
                    let isSelected = userProfile.fitnessLevel == level.id
                    Button {
                        userProfile.fitnessLevel = level.id
                        dismiss()
                    } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(level.id.capitalized)
                                    .font(.headline)
                                    .foregroundStyle(Color.white)
                                Text(level.desc)
                                    .font(.caption)
                                    .foregroundStyle(Color.appTextSecondary)
                            }
                            Spacer()
                            if isSelected {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundStyle(Color.appAccent)
                            }
                        }
                        .padding(14)
                        .background(isSelected ? Color.appAccentMuted : Color.appSurface)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                        .overlay {
                            if isSelected {
                                RoundedRectangle(cornerRadius: 12)
                                    .strokeBorder(Color.appAccent, lineWidth: 1)
                            }
                        }
                    }
                    .buttonStyle(.plain)
                }
            }

            Spacer()
        }
        .padding(24)
        .background(Color.appBackground.ignoresSafeArea())
        .preferredColorScheme(.dark)
    }
}

// MARK: – Vitals sub-views

private struct VitalStatItem: View {
    let icon:  String
    let value: String
    let label: String
    let color: Color

    var body: some View {
        VStack(spacing: 6) {
            Image(systemName: icon)
                .foregroundStyle(color)
                .font(.title3)
            Text(value)
                .font(.headline.bold())
                .foregroundStyle(Color.white)
                .contentTransition(.numericText())
            Text(label)
                .font(.caption2)
                .foregroundStyle(Color.appTextSecondary)
        }
        .frame(maxWidth: .infinity)
    }
}

private struct VitalsSheet: View {
    let heartRate:  Double
    let sleepHours: Double

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("Vitals")
                    .font(.title2.bold())
                    .foregroundStyle(Color.white)
                    .padding(.top, 8)

                vitalRow(
                    icon:  "heart.fill",
                    title: "Heart Rate",
                    value: heartRate > 0 ? "\(Int(heartRate)) bpm" : "No data",
                    note:  "Average resting heart rate today",
                    color: Color(hex: "#EF4444")
                )
                vitalRow(
                    icon:  "moon.fill",
                    title: "Sleep",
                    value: sleepHours > 0 ? String(format: "%.1f hours", sleepHours) : "No data",
                    note:  "Total sleep recorded last night",
                    color: Color(hex: "#3B82F6")
                )

                if heartRate == 0 && sleepHours == 0 {
                    Text("No vitals data available. Make sure Apple Health has Heart Rate and Sleep data, and that FitSphere has permission to read it.")
                        .font(.caption)
                        .foregroundStyle(Color.appTextMuted)
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: .infinity)
                        .padding(.top, 8)
                }
            }
            .padding(20)
        }
        .background(Color.appBackground.ignoresSafeArea())
        .preferredColorScheme(.dark)
    }

    private func vitalRow(icon: String, title: String, value: String, note: String, color: Color) -> some View {
        HStack(spacing: 14) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundStyle(color)
                .frame(width: 32)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.subheadline.bold()).foregroundStyle(Color.white)
                Text(note).font(.caption).foregroundStyle(Color.appTextSecondary)
            }
            Spacer()
            Text(value).font(.headline.bold()).foregroundStyle(color)
        }
        .padding(14)
        .background(Color.appSurface)
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}

private struct PressableButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1.0)
            .animation(.spring(response: 0.3, dampingFraction: 0.7), value: configuration.isPressed)
    }
}
