import SwiftUI

struct WorkoutRecommendationView: View {
    @Binding var selectedTab: Int
    @EnvironmentObject var userProfile: UserProfile
    @EnvironmentObject var scheduleStore: WorkoutScheduleStore
    @StateObject private var viewModel = WorkoutViewModel.shared
    @State private var showChat           = false
    @State private var showCatalogSheet   = false
    @State private var showTemplateSheet  = false
    @State private var showAISheet        = false

    var body: some View {
        NavigationStack {
            ZStack(alignment: .bottomTrailing) {
                Group {
                    if scheduleStore.hasTodaySchedule {
                        todayScheduleView
                    } else {
                        noScheduleTodayView
                    }
                }
                .background(Color.appBackground.ignoresSafeArea())
                .navigationTitle("Workout")
                .navigationBarTitleDisplayMode(.large)

                Button { showChat = true } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "message.fill")
                        Text("Ask AI Coach")
                    }
                    .font(.subheadline.bold())
                    .foregroundStyle(Color.white)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)
                    .background(Color.appAccent)
                    .clipShape(RoundedRectangle(cornerRadius: 24))
                    .shadow(color: Color.appAccent.opacity(0.4), radius: 8, x: 0, y: 4)
                }
                .padding(.trailing, 20)
                .padding(.bottom, 28)
            }
        }
        .sheet(isPresented: $showChat) {
            AICoachChatView(viewModel: viewModel)
                .environmentObject(userProfile)
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)
        }
        .task {
            viewModel.loadCachedPlan()
            if viewModel.workoutPlan == nil {
                await viewModel.fetchWorkout(profile: userProfile)
            }
        }
        .sheet(isPresented: $showTemplateSheet) {
            WorkoutTemplateSheet()
                .environmentObject(scheduleStore)
        }
        .sheet(isPresented: $showAISheet) {
            AIRecommendationSheet()
                .environmentObject(scheduleStore)
                .environmentObject(userProfile)
        }
        .sheet(isPresented: $showCatalogSheet) {
            ExerciseCatalogSheet(
                alreadyAddedNames: scheduleStore.todayExerciseNames,
                dismissOnAdd: false,
                onAdd: { exerciseName in
                    if let entry = scheduleStore.todayEntries.first {
                        var updated = entry
                        if !updated.exercises.contains(exerciseName) {
                            updated.exercises.append(exerciseName)
                            scheduleStore.update(updated)
                        }
                    } else {
                        let newEntry = WorkoutScheduleEntry(
                            date: Date(),
                            title: "Today's Workout",
                            exercises: [exerciseName],
                            durationMinutes: 45,
                            colorTag: "green"
                        )
                        scheduleStore.add(newEntry)
                    }
                }
            )
            .presentationDetents([.large])
            .presentationDragIndicator(.visible)
        }
    }

    // MARK: – No schedule empty state

    private var noScheduleTodayView: some View {
        VStack(spacing: 24) {
            Spacer()
            Image(systemName: "calendar.badge.exclamationmark")
                .font(.system(size: 56))
                .foregroundStyle(Color.appTextMuted)
            VStack(spacing: 8) {
                Text("No Workout Today")
                    .font(.title3.bold())
                    .foregroundStyle(Color.white)
                Text("Schedule a workout in Calendar,\nor add exercises directly.")
                    .font(.subheadline)
                    .foregroundStyle(Color.appTextSecondary)
                    .multilineTextAlignment(.center)
            }
            VStack(spacing: 12) {
                Button {
                    showCatalogSheet = true
                } label: {
                    Text("Add Exercises")
                        .font(.subheadline.bold())
                        .foregroundStyle(Color.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(Color.appAccent)
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                }
                .buttonStyle(.plain)

                Button {
                    selectedTab = 4
                } label: {
                    Text("Go to Calendar")
                        .font(.subheadline.bold())
                        .foregroundStyle(Color.appAccent)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(Color.appSurface)
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 32)

            VStack(spacing: 10) {
                Button {
                    showTemplateSheet = true
                } label: {
                    HStack(spacing: 10) {
                        Image(systemName: "list.bullet.clipboard")
                            .font(.title3)
                            .foregroundStyle(Color.appAccent)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Choose a Template")
                                .font(.subheadline.bold())
                                .foregroundStyle(Color.white)
                            Text("\(WorkoutTemplateLibrary.all.count) ready-made workouts")
                                .font(.caption)
                                .foregroundStyle(Color.appTextSecondary)
                        }
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.caption)
                            .foregroundStyle(Color.appTextSecondary)
                    }
                    .padding(14)
                    .background(Color.appSurface)
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                    .overlay(
                        RoundedRectangle(cornerRadius: 14)
                            .stroke(Color.appSurfaceUp, lineWidth: 1)
                    )
                }
                .buttonStyle(.plain)
                .padding(.horizontal)

                Button {
                    showAISheet = true
                } label: {
                    HStack(spacing: 10) {
                        Image(systemName: "sparkles")
                            .font(.title3)
                            .foregroundStyle(Color.white)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Get AI Recommendation")
                                .font(.subheadline.bold())
                                .foregroundStyle(Color.white)
                            Text("Personalized just for you")
                                .font(.caption)
                                .foregroundStyle(Color.white.opacity(0.7))
                        }
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.caption)
                            .foregroundStyle(Color.white.opacity(0.7))
                    }
                    .padding(14)
                    .background(Color.appAccent)
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                }
                .buttonStyle(.plain)
                .padding(.horizontal)
            }

            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: – Today's schedule view

    private var todayScheduleView: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {

                ForEach(scheduleStore.todayEntries) { entry in
                    VStack(alignment: .leading, spacing: 12) {

                        HStack(spacing: 10) {
                            RoundedRectangle(cornerRadius: 3)
                                .fill(Color.fromTag(entry.colorTag))
                                .frame(width: 4, height: 44)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(entry.title)
                                    .font(.headline.bold())
                                    .foregroundStyle(Color.white)
                                HStack(spacing: 8) {
                                    Label {
                                        Text(entry.date, format: .dateTime.hour().minute())
                                    } icon: {
                                        Image(systemName: "clock")
                                    }
                                    .font(.caption)
                                    .foregroundStyle(Color.appTextSecondary)
                                    Label("\(entry.durationMinutes) min", systemImage: "timer")
                                        .font(.caption)
                                        .foregroundStyle(Color.appTextSecondary)
                                }
                            }
                            Spacer()
                            if entry.isCompleted {
                                Label("Done", systemImage: "checkmark.circle.fill")
                                    .font(.caption.bold())
                                    .foregroundStyle(Color.appAccent)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 4)
                                    .background(Color.appAccentMuted)
                                    .clipShape(Capsule())
                            }
                        }
                        .padding(14)
                        .background(Color.appSurface)
                        .clipShape(RoundedRectangle(cornerRadius: 16))

                        if !entry.exercises.isEmpty {
                            Text("EXERCISES")
                                .font(.caption.bold())
                                .foregroundStyle(Color.appTextSecondary)
                                .padding(.horizontal, 2)

                            ForEach(entry.exercises, id: \.self) { exName in
                                let catalog = ExerciseCatalogService.shared.exercises.first {
                                    $0.name.lowercased() == exName.lowercased()
                                }
                                ScheduleExerciseRow(
                                    entryId:        entry.id,
                                    name:           exName,
                                    muscleGroup:    catalog?.muscleGroup ?? "full",
                                    poseDetectable: catalog?.poseDetectable ?? false,
                                    icon:           catalog?.icon ?? "figure.strengthtraining.traditional",
                                    onFormCheck:    { selectedTab = 2 }
                                )
                                .environmentObject(scheduleStore)
                            }
                        }
                    }
                }

                Button {
                    showCatalogSheet = true
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "plus.circle.fill")
                            .foregroundStyle(Color.appAccent)
                        Text("Add Exercise to Today")
                            .font(.subheadline.bold())
                            .foregroundStyle(Color.appAccent)
                        Spacer()
                    }
                    .padding(14)
                    .background(Color.appSurface)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(Color.appAccent.opacity(0.3), lineWidth: 1)
                    )
                }
                .buttonStyle(.plain)

                Spacer(minLength: 80)
            }
            .padding(.horizontal)
            .padding(.top, 8)
        }
    }
}

// MARK: – Sub-views

private struct ScheduleExerciseRow: View {
    let entryId: UUID
    let name: String
    let muscleGroup: String
    let poseDetectable: Bool
    let icon: String
    var onFormCheck: (() -> Void)? = nil

    @EnvironmentObject var scheduleStore: WorkoutScheduleStore
    @State private var showDetail = false
    @State private var isResting = false
    @State private var restSecondsLeft = 0
    @State private var restTimer: Timer? = nil

    private var catalog: CatalogExercise? {
        ExerciseCatalogService.shared.exercises.first { $0.name.lowercased() == name.lowercased() }
    }

    private var isCompleted: Bool {
        scheduleStore.isExerciseCompleted(entryId: entryId, exerciseName: name)
    }

    private var muscleColor: Color {
        switch muscleGroup {
        case "upper": return Color(hex: "#3B82F6")
        case "lower": return Color(hex: "#F59E0B")
        case "core":  return Color(hex: "#8B5CF6")
        default:      return Color.appAccent
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            Button { showDetail = true } label: {
                HStack(spacing: 12) {
                    Button {
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                            scheduleStore.toggleExerciseComplete(
                                entryId: entryId,
                                exerciseName: name
                            )
                        }
                    } label: {
                        Image(systemName: isCompleted ? "checkmark.circle.fill" : "circle")
                            .font(.title3)
                            .foregroundStyle(isCompleted ? Color.appAccent : Color.appTextMuted)
                    }
                    .buttonStyle(.plain)

                    Image(systemName: icon)
                        .font(.title3)
                        .foregroundStyle(isCompleted ? Color.appTextMuted : muscleColor)
                        .frame(width: 30)

                    VStack(alignment: .leading, spacing: 2) {
                        Text(name)
                            .font(.subheadline.bold())
                            .foregroundStyle(isCompleted ? Color.appTextMuted : Color.white)
                            .strikethrough(isCompleted, color: Color.appTextMuted)
                        HStack(spacing: 6) {
                            Text(muscleGroup.capitalized)
                                .font(.caption2)
                                .foregroundStyle(isCompleted ? Color.appTextMuted : muscleColor.opacity(0.8))
                            if let cat = catalog {
                                Text("·")
                                    .font(.caption2)
                                    .foregroundStyle(Color.appTextMuted)
                                Text("\(cat.sets)×\(cat.reps)")
                                    .font(.caption2.bold())
                                    .foregroundStyle(isCompleted ? Color.appTextMuted : Color.appTextSecondary)
                            }
                        }
                    }

                    Spacer()

                    if isResting {
                        Text("\(restSecondsLeft)s")
                            .font(.caption.bold())
                            .foregroundStyle(Color.appWarning)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(Color.appWarning.opacity(0.15))
                            .clipShape(Capsule())
                    } else {
                        HStack(spacing: 8) {
                            if poseDetectable && !isCompleted {
                                Button {
                                    onFormCheck?()
                                } label: {
                                    Image(systemName: "camera.fill")
                                        .font(.caption)
                                        .foregroundStyle(Color.appAccent)
                                        .padding(6)
                                        .background(Color.appAccentMuted)
                                        .clipShape(Circle())
                                }
                                .buttonStyle(.plain)
                            }
                            Image(systemName: "chevron.right")
                                .font(.caption2)
                                .foregroundStyle(Color.appTextMuted)
                        }
                    }
                }
                .padding(12)
            }
            .buttonStyle(.plain)

            if isResting, let cat = catalog {
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Rectangle()
                            .fill(Color.appSurfaceUp)
                            .frame(height: 3)
                        Rectangle()
                            .fill(Color.appWarning)
                            .frame(
                                width: geo.size.width * CGFloat(restSecondsLeft) / CGFloat(cat.restSeconds),
                                height: 3
                            )
                            .animation(.linear(duration: 1), value: restSecondsLeft)
                    }
                }
                .frame(height: 3)
            }
        }
        .background(isCompleted ? Color.appSurface.opacity(0.5) : Color.appSurface)
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .onDisappear {
            restTimer?.invalidate()
            restTimer = nil
        }
        .sheet(isPresented: $showDetail) {
            ExerciseDetailSheet(
                name: name,
                muscleGroup: muscleGroup,
                muscleColor: muscleColor,
                icon: icon,
                catalog: catalog,
                isCompleted: isCompleted,
                poseDetectable: poseDetectable,
                onFormCheck: onFormCheck,
                onRestStart: { startRest() },
                onToggleComplete: {
                    scheduleStore.toggleExerciseComplete(
                        entryId: entryId,
                        exerciseName: name
                    )
                }
            )
            .presentationDetents([.large])
            .presentationDragIndicator(.visible)
        }
    }

    private func startRest() {
        guard let cat = catalog, !isResting else { return }
        restSecondsLeft = cat.restSeconds
        isResting = true
        restTimer?.invalidate()
        restTimer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { timer in
            DispatchQueue.main.async {
                if self.restSecondsLeft > 0 {
                    self.restSecondsLeft -= 1
                } else {
                    timer.invalidate()
                    self.restTimer = nil
                    self.isResting = false
                }
            }
        }
    }
}

private struct ExerciseDetailSheet: View {
    let name: String
    let muscleGroup: String
    let muscleColor: Color
    let icon: String
    let catalog: CatalogExercise?
    let isCompleted: Bool
    let poseDetectable: Bool
    var onFormCheck: (() -> Void)?
    var onRestStart: (() -> Void)?
    var onToggleComplete: (() -> Void)?

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {

                HStack(spacing: 14) {
                    ZStack {
                        Circle()
                            .fill(muscleColor.opacity(0.15))
                            .frame(width: 56, height: 56)
                        Image(systemName: icon)
                            .font(.title2)
                            .foregroundStyle(muscleColor)
                    }
                    VStack(alignment: .leading, spacing: 4) {
                        Text(name)
                            .font(.title3.bold())
                            .foregroundStyle(Color.white)
                        HStack(spacing: 8) {
                            Text(muscleGroup.capitalized)
                                .font(.caption.bold())
                                .foregroundStyle(muscleColor)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .background(muscleColor.opacity(0.15))
                                .clipShape(Capsule())
                            if isCompleted {
                                Label("Completed", systemImage: "checkmark.circle.fill")
                                    .font(.caption.bold())
                                    .foregroundStyle(Color.appAccent)
                            }
                        }
                    }
                    Spacer()
                }

                if let cat = catalog {
                    HStack(spacing: 0) {
                        StatPill(value: "\(cat.sets)", label: "Sets")
                        Divider().background(Color.appSurfaceUp).frame(height: 32)
                        StatPill(value: cat.reps, label: "Reps")
                        Divider().background(Color.appSurfaceUp).frame(height: 32)
                        StatPill(value: "\(cat.restSeconds)s", label: "Rest")
                    }
                    .background(Color.appSurface)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                }

                if let cat = catalog, !cat.targetMuscles.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("TARGET MUSCLES")
                            .font(.caption.bold())
                            .foregroundStyle(Color.appTextSecondary)
                        FlowLayout(spacing: 6) {
                            ForEach(cat.targetMuscles, id: \.self) { muscle in
                                Text(muscle)
                                    .font(.caption.bold())
                                    .foregroundStyle(muscleColor)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 5)
                                    .background(muscleColor.opacity(0.12))
                                    .clipShape(Capsule())
                            }
                        }
                    }
                }

                if let cat = catalog, !cat.instructions.isEmpty {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("HOW TO PERFORM")
                            .font(.caption.bold())
                            .foregroundStyle(Color.appTextSecondary)
                        VStack(alignment: .leading, spacing: 8) {
                            ForEach(Array(cat.instructions.enumerated()), id: \.offset) { i, step in
                                HStack(alignment: .top, spacing: 12) {
                                    Text("\(i + 1)")
                                        .font(.caption.bold())
                                        .foregroundStyle(muscleColor)
                                        .frame(width: 20, height: 20)
                                        .background(muscleColor.opacity(0.15))
                                        .clipShape(Circle())
                                    Text(step)
                                        .font(.subheadline)
                                        .foregroundStyle(Color.white)
                                        .fixedSize(horizontal: false, vertical: true)
                                }
                            }
                        }
                        .padding(14)
                        .background(Color.appSurface)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                }

                if let cat = catalog, !cat.tips.isEmpty {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("PRO TIPS")
                            .font(.caption.bold())
                            .foregroundStyle(Color.appTextSecondary)
                        VStack(alignment: .leading, spacing: 6) {
                            ForEach(cat.tips, id: \.self) { tip in
                                HStack(alignment: .top, spacing: 8) {
                                    Image(systemName: "lightbulb.fill")
                                        .font(.caption)
                                        .foregroundStyle(Color(hex: "#F59E0B"))
                                    Text(tip)
                                        .font(.subheadline)
                                        .foregroundStyle(Color.appTextSecondary)
                                        .fixedSize(horizontal: false, vertical: true)
                                }
                            }
                        }
                        .padding(14)
                        .background(Color.appSurface)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                }

                VStack(spacing: 10) {
                    if let cat = catalog {
                        Button {
                            onRestStart?()
                            dismiss()
                        } label: {
                            HStack(spacing: 8) {
                                Image(systemName: "timer")
                                Text("Start \(cat.restSeconds)s Rest Timer")
                                    .font(.subheadline.bold())
                            }
                            .foregroundStyle(Color.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(Color(hex: "#F59E0B"))
                            .clipShape(RoundedRectangle(cornerRadius: 14))
                        }
                        .buttonStyle(.plain)
                    }

                    if poseDetectable {
                        Button {
                            onFormCheck?()
                            dismiss()
                        } label: {
                            HStack(spacing: 8) {
                                Image(systemName: "camera.fill")
                                Text("Check Form with Camera")
                                    .font(.subheadline.bold())
                            }
                            .foregroundStyle(Color.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(Color.appAccent)
                            .clipShape(RoundedRectangle(cornerRadius: 14))
                        }
                        .buttonStyle(.plain)
                    }

                    Button {
                        onToggleComplete?()
                        dismiss()
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: isCompleted
                                  ? "arrow.uturn.backward.circle"
                                  : "checkmark.circle.fill")
                            Text(isCompleted ? "Mark as Incomplete" : "Mark as Done")
                                .font(.subheadline.bold())
                        }
                        .foregroundStyle(isCompleted ? Color.appTextSecondary : Color.appAccent)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(isCompleted ? Color.appSurface : Color.appAccentMuted)
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(20)
        }
        .background(Color.appBackground.ignoresSafeArea())
        .preferredColorScheme(.dark)
    }
}

private struct StatPill: View {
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
        .padding(.vertical, 12)
    }
}

private struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? 0
        var x: CGFloat = 0
        var y: CGFloat = 0
        var rowHeight: CGFloat = 0

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x + size.width > width && x > 0 {
                y += rowHeight + spacing
                x = 0
                rowHeight = 0
            }
            rowHeight = max(rowHeight, size.height)
            x += size.width + spacing
        }
        return CGSize(width: width, height: y + rowHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX
        var y = bounds.minY
        var rowHeight: CGFloat = 0

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x + size.width > bounds.maxX && x > bounds.minX {
                y += rowHeight + spacing
                x = bounds.minX
                rowHeight = 0
            }
            subview.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
            rowHeight = max(rowHeight, size.height)
            x += size.width + spacing
        }
    }
}
