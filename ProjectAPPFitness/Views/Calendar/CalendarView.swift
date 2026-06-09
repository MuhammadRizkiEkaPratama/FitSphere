import SwiftUI
import Charts

struct CalendarView: View {
    @EnvironmentObject var scheduleStore: WorkoutScheduleStore
    @EnvironmentObject var sessionStore:  SessionStore
    @State private var selectedDate:    Date                    = Date()
    @State private var displayMonth:    Date                    = Date()
    @State private var showAddSheet:    Bool                    = false
    @State private var showDetailSheet: WorkoutScheduleEntry?   = nil

    private let calendar = Calendar.current
    private let gridColumns = Array(repeating: GridItem(.flexible(), spacing: 2), count: 7)

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    monthNavigator
                    if let next = nextUpcomingEntry {
                        nextWorkoutBanner(entry: next)
                    }
                    weekdayHeaders
                    dayGrid
                    Divider()
                        .background(Color.appSurfaceUp)
                    selectedDaySection
                    monthSummaryStrip
                    analyticsSection
                }
                .padding()
            }
            .background(Color.appBackground.ignoresSafeArea())
            .navigationTitle("Calendar")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        showAddSheet = true
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .font(.title3)
                            .foregroundStyle(Color.appAccent)
                    }
                }
            }
            .sheet(isPresented: $showAddSheet) {
                NavigationStack {
                    AddWorkoutSheet(preselectedDate: selectedDate)
                }
                .environmentObject(scheduleStore)
            }
            .sheet(item: $showDetailSheet) { entry in
                WorkoutEntryDetailSheet(entry: entry)
                    .environmentObject(scheduleStore)
            }
        }
    }

    // MARK: – Month navigator

    private var monthNavigator: some View {
        HStack {
            Button { navigateMonth(by: -1) } label: {
                Image(systemName: "chevron.left")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(Color.appAccent)
                    .frame(width: 36, height: 36)
                    .background(Color.appSurface)
                    .clipShape(Circle())
            }
            Spacer()
            Text(monthYearString(for: displayMonth))
                .font(.title3.bold())
                .foregroundStyle(Color.white)
            Spacer()
            Button { navigateMonth(by: 1) } label: {
                Image(systemName: "chevron.right")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(Color.appAccent)
                    .frame(width: 36, height: 36)
                    .background(Color.appSurface)
                    .clipShape(Circle())
            }
        }
    }

    // MARK: – Weekday headers

    private var weekdayHeaders: some View {
        HStack(spacing: 0) {
            ForEach(calendar.veryShortWeekdaySymbols, id: \.self) { symbol in
                Text(symbol)
                    .font(.caption2.bold())
                    .foregroundStyle(Color.appTextMuted)
                    .frame(maxWidth: .infinity)
            }
        }
    }

    // MARK: – Next workout banner

    private var nextUpcomingEntry: WorkoutScheduleEntry? {
        let startOfToday = calendar.startOfDay(for: Date())
        return scheduleStore.entries
            .filter { !$0.isCompleted && $0.date >= startOfToday }
            .sorted { $0.date < $1.date }
            .first
    }

    private func nextWorkoutBanner(entry: WorkoutScheduleEntry) -> some View {
        Button {
            // Navigate calendar to that date
            selectedDate  = entry.date
            displayMonth  = entry.date
        } label: {
            HStack(spacing: 12) {
                ZStack {
                    Circle()
                        .fill(Color.fromTag(entry.colorTag).opacity(0.18))
                        .frame(width: 44, height: 44)
                    Image(systemName: "calendar.badge.clock")
                        .font(.system(size: 20))
                        .foregroundStyle(Color.fromTag(entry.colorTag))
                }

                VStack(alignment: .leading, spacing: 3) {
                    Text("NEXT WORKOUT")
                        .font(.caption2.bold())
                        .foregroundStyle(Color.appTextSecondary)
                        .tracking(0.5)
                    Text(entry.title)
                        .font(.subheadline.bold())
                        .foregroundStyle(Color.white)
                    Text(entry.date, format: .dateTime.weekday(.wide).month().day().hour().minute())
                        .font(.caption)
                        .foregroundStyle(Color.appTextSecondary)
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 4) {
                    Text("\(entry.durationMinutes)m")
                        .font(.caption.bold())
                        .foregroundStyle(Color.appTextSecondary)
                    Image(systemName: "chevron.right")
                        .font(.caption2)
                        .foregroundStyle(Color.appTextMuted)
                }
            }
            .padding(12)
            .background(Color.appSurface)
            .clipShape(RoundedRectangle(cornerRadius: 14))
            .overlay(
                RoundedRectangle(cornerRadius: 14)
                    .stroke(Color.fromTag(entry.colorTag).opacity(0.35), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }

    // MARK: – Day grid

    private var dayGrid: some View {
        let days = daysInDisplayMonth()
        return LazyVGrid(columns: gridColumns, spacing: 8) {
            ForEach(Array(days.enumerated()), id: \.offset) { _, optDate in
                if let date = optDate {
                    let dayEntries    = scheduleStore.entries(for: date)
                    let hasEntry      = !dayEntries.isEmpty
                    let hasCompleted  = dayEntries.contains { $0.isCompleted }
                    let isToday       = calendar.isDateInToday(date)
                    let isSelected    = calendar.isDate(date, inSameDayAs: selectedDate)
                    DayCell(
                        date:         date,
                        isSelected:   isSelected,
                        isToday:      isToday,
                        hasEntry:     hasEntry,
                        hasCompleted: hasCompleted
                    )
                    .onTapGesture { selectedDate = date }
                } else {
                    Color.clear.frame(height: 44)
                }
            }
        }
    }

    // MARK: – Selected day

    private var selectedDaySection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(selectedDayTitle)
                    .font(.subheadline.bold())
                    .foregroundStyle(Color.white)
                Spacer()
                Button {
                    showAddSheet = true
                } label: {
                    Image(systemName: "plus.circle.fill")
                        .font(.title3)
                        .foregroundStyle(Color.appAccent)
                }
            }

            let dayEntries = scheduleStore.entries(for: selectedDate)
            if dayEntries.isEmpty {
                emptyDayState
            } else {
                ForEach(dayEntries) { entry in
                    EntryCard(entry: entry)
                        .onTapGesture { showDetailSheet = entry }
                }
            }
        }
    }

    private var emptyDayState: some View {
        VStack(spacing: 12) {
            Image(systemName: "calendar.badge.plus")
                .font(.system(size: 36))
                .foregroundStyle(Color.appTextMuted)
            Text("No workout scheduled")
                .font(.subheadline)
                .foregroundStyle(Color.appTextSecondary)
            Button("Add Workout") {
                showAddSheet = true
            }
            .font(.caption.bold())
            .foregroundStyle(Color.white)
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .background(Color.appAccent)
            .clipShape(RoundedRectangle(cornerRadius: 8))
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 24)
        .background(Color.appSurface)
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    // MARK: – Month summary

    private var monthSummaryStrip: some View {
        HStack(spacing: 12) {
            MiniStatCard(label: "Workouts",  value: "\(workoutsThisMonth)",  color: Color.appTextSecondary)
            MiniStatCard(label: "Completed", value: "\(completedThisMonth)", color: Color.appAccent)
            MiniStatCard(label: "Streak",    value: "\(currentStreak)d",     color: Color.appWarning)
        }
    }

    // MARK: – Helpers

    private func navigateMonth(by value: Int) {
        if let newDate = calendar.date(byAdding: .month, value: value, to: displayMonth) {
            displayMonth = newDate
        }
    }

    private func daysInDisplayMonth() -> [Date?] {
        guard
            let range    = calendar.range(of: .day, in: .month, for: displayMonth),
            let firstDay = calendar.date(from: calendar.dateComponents([.year, .month], from: displayMonth))
        else { return [] }

        // weekday returns 1=Sunday … 7=Saturday; grid starts on Sunday
        let firstWeekday  = calendar.component(.weekday, from: firstDay)
        let leadingEmpties = firstWeekday - 1

        var days: [Date?] = Array(repeating: nil, count: leadingEmpties)
        for dayIndex in range {
            if let date = calendar.date(byAdding: .day, value: dayIndex - 1, to: firstDay) {
                days.append(date)
            }
        }
        // Pad trailing cells to complete the last row
        let remainder = days.count % 7
        if remainder != 0 {
            days += Array(repeating: nil as Date?, count: 7 - remainder)
        }
        return days
    }

    private var selectedDayTitle: String {
        let f = DateFormatter()
        f.dateFormat = "EEEE, MMMM d"
        return f.string(from: selectedDate)
    }

    private func monthYearString(for date: Date) -> String {
        let f = DateFormatter()
        f.dateFormat = "MMMM yyyy"
        return f.string(from: date)
    }

    private var workoutsThisMonth: Int {
        scheduleStore.entries.filter {
            calendar.isDate($0.date, equalTo: displayMonth, toGranularity: .month)
        }.count
    }

    private var completedThisMonth: Int {
        scheduleStore.entries.filter {
            $0.isCompleted && calendar.isDate($0.date, equalTo: displayMonth, toGranularity: .month)
        }.count
    }

    private var currentStreak: Int {
        var streak    = 0
        var checkDate = calendar.startOfDay(for: Date())
        while true {
            let done = scheduleStore.entries.contains {
                $0.isCompleted && calendar.isDate($0.date, inSameDayAs: checkDate)
            }
            guard done else { break }
            streak += 1
            guard let prev = calendar.date(byAdding: .day, value: -1, to: checkDate) else { break }
            checkDate = prev
        }
        return streak
    }

    // MARK: – Analytics helpers

    private var monthEntries: [WorkoutScheduleEntry] {
        scheduleStore.entries.filter {
            calendar.isDate($0.date, equalTo: displayMonth, toGranularity: .month)
        }
    }

    private var monthCompleted: Int { monthEntries.filter { $0.isCompleted }.count }

    private var completionRate: Double {
        guard !monthEntries.isEmpty else { return 0 }
        return Double(monthCompleted) / Double(monthEntries.count)
    }

    private var weeklyBreakdown: [WeekBreakdown] {
        guard
            let monthStart = calendar.date(from: calendar.dateComponents([.year, .month], from: displayMonth)),
            let monthRange = calendar.range(of: .day, in: .month, for: displayMonth)
        else { return [] }

        let totalDays  = monthRange.count
        var weekGroups: [Int: (scheduled: Int, completed: Int)] = [:]

        for dayOffset in 0..<totalDays {
            guard let date = calendar.date(byAdding: .day, value: dayOffset, to: monthStart) else { continue }
            let weekOfMonth = calendar.component(.weekOfMonth, from: date)
            let dayEntries  = scheduleStore.entries(for: date)
            weekGroups[weekOfMonth, default: (0, 0)].scheduled += dayEntries.count
            weekGroups[weekOfMonth, default: (0, 0)].completed += dayEntries.filter { $0.isCompleted }.count
        }

        return weekGroups.keys.sorted().map { week in
            let g = weekGroups[week]!
            return WeekBreakdown(id: "W\(week)", week: "W\(week)", scheduled: g.scheduled, completed: g.completed)
        }
    }

    private var topExercises: [(name: String, count: Int)] {
        var counts: [String: Int] = [:]
        scheduleStore.entries.forEach { entry in
            entry.exercises.forEach { ex in counts[ex, default: 0] += 1 }
        }
        return counts.sorted { $0.value > $1.value }.prefix(5).map { ($0.key, $0.value) }
    }

    private var bestSession: ExerciseSession? {
        sessionStore.sessions.max { a, b in
            let aVal = a.repCount + Int(a.durationSeconds / 60)
            let bVal = b.repCount + Int(b.durationSeconds / 60)
            return aVal < bVal
        }
    }

    private var totalRepsAllTime: Int {
        sessionStore.sessions.reduce(0) { $0 + $1.repCount }
    }

    // MARK: – Analytics section

    private var analyticsSection: some View {
        VStack(alignment: .leading, spacing: 20) {

            Text("ANALYTICS")
                .font(.caption.bold())
                .foregroundStyle(Color.appTextSecondary)

            // Completion rate bar
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text("Completion Rate")
                        .font(.subheadline.bold())
                        .foregroundStyle(Color.white)
                    Spacer()
                    Text("\(Int(completionRate * 100))%")
                        .font(.subheadline.bold())
                        .foregroundStyle(Color.appAccent)
                }
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        RoundedRectangle(cornerRadius: 6)
                            .fill(Color.appSurfaceUp)
                            .frame(height: 10)
                        RoundedRectangle(cornerRadius: 6)
                            .fill(Color.appAccent)
                            .frame(width: geo.size.width * CGFloat(completionRate), height: 10)
                            .animation(.easeOut(duration: 0.8), value: completionRate)
                    }
                }
                .frame(height: 10)
                HStack {
                    Text("\(monthCompleted) completed")
                        .font(.caption)
                        .foregroundStyle(Color.appTextMuted)
                    Spacer()
                    Text("\(monthEntries.count) scheduled")
                        .font(.caption)
                        .foregroundStyle(Color.appTextMuted)
                }
            }
            .padding(14)
            .background(Color.appSurface)
            .clipShape(RoundedRectangle(cornerRadius: 12))

            // Weekly breakdown grouped bar chart
            if !weeklyBreakdown.isEmpty {
                VStack(alignment: .leading, spacing: 10) {
                    Text("Weekly Breakdown")
                        .font(.subheadline.bold())
                        .foregroundStyle(Color.white)

                    Chart {
                        ForEach(weeklyBreakdown) { item in
                            BarMark(
                                x: .value("Week",  item.week),
                                y: .value("Count", item.scheduled),
                                width: .ratio(0.4)
                            )
                            .foregroundStyle(Color.appSurfaceUp)
                            .position(by: .value("Type", "Scheduled"))
                            .cornerRadius(4)

                            BarMark(
                                x: .value("Week",  item.week),
                                y: .value("Count", item.completed),
                                width: .ratio(0.4)
                            )
                            .foregroundStyle(Color.appAccent)
                            .position(by: .value("Type", "Completed"))
                            .cornerRadius(4)
                        }
                    }
                    .frame(height: 120)
                    .chartYAxis {
                        AxisMarks(values: .automatic) { _ in
                            AxisGridLine().foregroundStyle(Color.appSurfaceUp)
                            AxisValueLabel()
                                .foregroundStyle(Color.appTextMuted)
                                .font(.caption2)
                        }
                    }
                    .chartXAxis {
                        AxisMarks(values: .automatic) { _ in
                            AxisValueLabel()
                                .foregroundStyle(Color.appTextSecondary)
                                .font(.caption2)
                        }
                    }
                    .chartForegroundStyleScale([
                        "Scheduled": Color.appSurfaceUp,
                        "Completed": Color.appAccent
                    ])
                    .chartLegend(position: .bottom, alignment: .leading)
                }
                .padding(14)
                .background(Color.appSurface)
                .clipShape(RoundedRectangle(cornerRadius: 12))
            }

            // Top exercises
            if !topExercises.isEmpty {
                VStack(alignment: .leading, spacing: 10) {
                    Text("Top Exercises")
                        .font(.subheadline.bold())
                        .foregroundStyle(Color.white)

                    ForEach(Array(topExercises.enumerated()), id: \.offset) { index, item in
                        HStack {
                            Text("\(index + 1).")
                                .font(.caption.bold())
                                .foregroundStyle(Color.appTextMuted)
                                .frame(width: 20, alignment: .leading)
                            Text(item.name)
                                .font(.subheadline)
                                .foregroundStyle(Color.white)
                            Spacer()
                            Text("\(item.count)×")
                                .font(.caption.bold())
                                .foregroundStyle(Color.appAccent)
                        }
                        if index < topExercises.count - 1 {
                            Divider().background(Color.appSurfaceUp)
                        }
                    }
                }
                .padding(14)
                .background(Color.appSurface)
                .clipShape(RoundedRectangle(cornerRadius: 12))
            }

            // Personal bests
            HStack(spacing: 12) {
                PersonalBestCard(
                    icon:  "repeat",
                    value: "\(totalRepsAllTime)",
                    label: "Total Reps"
                )
                if let best = bestSession {
                    PersonalBestCard(
                        icon:  "star.fill",
                        value: best.exerciseName.capitalized,
                        label: "Best Exercise"
                    )
                    PersonalBestCard(
                        icon:  "clock",
                        value: best.durationFormatted,
                        label: "Longest Session"
                    )
                }
            }
        }
    }
}

// MARK: – Day cell

private struct DayCell: View {
    let date:         Date
    let isSelected:   Bool
    let isToday:      Bool
    let hasEntry:     Bool
    let hasCompleted: Bool

    var body: some View {
        VStack(spacing: 3) {
            ZStack {
                if hasCompleted {
                    Circle().fill(Color.appAccent)
                } else if isSelected && isToday {
                    Circle().fill(Color.appAccent.opacity(0.2))
                    Circle().stroke(Color.appAccent, lineWidth: 2)
                } else if isSelected {
                    Circle().stroke(Color.appAccent, lineWidth: 1.5)
                } else if isToday {
                    Circle().stroke(Color.appAccentMuted, lineWidth: 1)
                }
                Text("\(Calendar.current.component(.day, from: date))")
                    .font(.caption.bold())
                    .foregroundStyle(
                        hasCompleted ? Color.appBackground :
                        isToday      ? Color.appAccent : Color.white
                    )
            }
            .frame(width: 32, height: 32)

            Circle()
                .fill(hasEntry && !hasCompleted ? Color.appAccentMuted : Color.clear)
                .frame(width: 4, height: 4)
        }
        .frame(maxWidth: .infinity)
        .frame(height: 44)
    }
}

// MARK: – Entry card

private struct EntryCard: View {
    let entry: WorkoutScheduleEntry

    private var exerciseIcon: String {
        let lower = entry.exercises.map { $0.lowercased() }.joined()
        if lower.contains("run") || lower.contains("cardio") || lower.contains("jog") {
            return "figure.run"
        }
        return "figure.strengthtraining.traditional"
    }

    private var exerciseLabel: String {
        guard !entry.exercises.isEmpty else { return "" }
        if entry.exercises.count <= 2 { return entry.exercises.joined(separator: ", ") }
        return "\(entry.exercises.prefix(2).joined(separator: ", ")) +\(entry.exercises.count - 2) more"
    }

    var body: some View {
        HStack(spacing: 0) {
            RoundedRectangle(cornerRadius: 2)
                .fill(Color.fromTag(entry.colorTag))
                .frame(width: 4)
                .padding(.vertical, 4)

            HStack(spacing: 10) {
                Image(systemName: exerciseIcon)
                    .font(.system(size: 20))
                    .foregroundStyle(Color.fromTag(entry.colorTag))
                    .frame(width: 28)

                VStack(alignment: .leading, spacing: 3) {
                    Text(entry.title)
                        .font(.subheadline.bold())
                        .foregroundStyle(Color.white)
                    if !entry.exercises.isEmpty {
                        Text(exerciseLabel)
                            .font(.caption)
                            .foregroundStyle(Color.appTextSecondary)
                    }
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 4) {
                    Text("\(entry.durationMinutes)m")
                        .font(.caption.bold())
                        .foregroundStyle(Color.appTextSecondary)
                    if entry.isCompleted {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.caption)
                            .foregroundStyle(Color.appAccent)
                    }
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
        }
        .background(Color.appSurface)
        .clipShape(RoundedRectangle(cornerRadius: 10))
    }
}

// MARK: – Analytics support types

private struct WeekBreakdown: Identifiable {
    let id:        String
    let week:      String
    let scheduled: Int
    let completed: Int
}

private struct PersonalBestCard: View {
    let icon:  String
    let value: String
    let label: String

    var body: some View {
        VStack(spacing: 6) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundStyle(Color.appAccent)
            Text(value)
                .font(.subheadline.bold())
                .foregroundStyle(Color.white)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Text(label)
                .font(.caption2)
                .foregroundStyle(Color.appTextMuted)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .background(Color.appSurface)
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}

// MARK: – Mini stat card

private struct MiniStatCard: View {
    let label: String
    let value: String
    let color: Color

    var body: some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.title3.bold())
                .foregroundStyle(color)
            Text(label)
                .font(.caption2)
                .foregroundStyle(Color.appTextMuted)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .background(Color.appSurface)
        .clipShape(RoundedRectangle(cornerRadius: 10))
    }
}

