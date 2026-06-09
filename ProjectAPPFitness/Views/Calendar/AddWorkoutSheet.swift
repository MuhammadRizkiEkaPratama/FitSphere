import SwiftUI

struct AddWorkoutSheet: View {
    @EnvironmentObject var scheduleStore: WorkoutScheduleStore
    @Environment(\.dismiss) private var dismiss

    var editingEntry:    WorkoutScheduleEntry? = nil
    var preselectedDate: Date                  = Date()

    @State private var title:           String  = ""
    @State private var selectedDate:    Date    = Date()
    @State private var selectedTime:    Date    = Date()
    @State private var durationMinutes: Int     = 45
    @State private var exercises:         [String] = []
    @State private var showCatalogPicker: Bool    = false
    @State private var colorTag:          String  = "green"
    @State private var notes:           String  = ""
    @State private var reminderMinutes: Int     = 30
    @State private var enableReminder:  Bool    = true
    @State private var showPermissionAlert: Bool = false

    private let colorOptions = ["green", "blue", "orange", "purple"]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {

                // Title
                fieldSection("Workout Title") {
                    TextField("e.g. Upper Body Day", text: $title)
                        .padding(12)
                        .background(Color.appSurface)
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                        .foregroundStyle(Color.white)
                }

                // Date + Time
                fieldSection("Date & Time") {
                    HStack(spacing: 12) {
                        DatePicker("Date", selection: $selectedDate, displayedComponents: .date)
                            .labelsHidden()
                        DatePicker("Time", selection: $selectedTime, displayedComponents: .hourAndMinute)
                            .labelsHidden()
                        Spacer()
                    }
                    .tint(Color.appAccent)
                    .foregroundStyle(Color.white)
                }

                // Duration
                fieldSection("Duration") {
                    Stepper("Duration: \(durationMinutes) min",
                            value: $durationMinutes, in: 5...180, step: 5)
                        .foregroundStyle(Color.white)
                }

                // Exercise list
                fieldSection("Exercises") {
                    VStack(spacing: 8) {
                        ForEach(exercises, id: \.self) { exercise in
                            let catalog = ExerciseCatalogService.shared.exercises.first {
                                $0.name.lowercased() == exercise.lowercased()
                            }
                            HStack(spacing: 10) {
                                Image(systemName: catalog?.icon ?? "figure.strengthtraining.traditional")
                                    .font(.subheadline)
                                    .foregroundStyle(muscleColor(catalog?.muscleGroup ?? "full"))
                                    .frame(width: 22)
                                VStack(alignment: .leading, spacing: 1) {
                                    Text(exercise)
                                        .font(.subheadline)
                                        .foregroundStyle(Color.white)
                                    if let cat = catalog {
                                        Text("\(cat.sets) sets · \(cat.reps) reps")
                                            .font(.caption2)
                                            .foregroundStyle(Color.appTextMuted)
                                    }
                                }
                                Spacer()
                                Button {
                                    exercises.removeAll { $0 == exercise }
                                } label: {
                                    Image(systemName: "minus.circle.fill")
                                        .foregroundStyle(Color.appDanger)
                                }
                                .buttonStyle(.plain)
                            }
                            .padding(10)
                            .background(Color.appSurface)
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                        }

                        // Catalog picker button
                        Button {
                            showCatalogPicker = true
                        } label: {
                            HStack(spacing: 8) {
                                Image(systemName: "plus.circle.fill")
                                    .foregroundStyle(Color.appAccent)
                                Text(exercises.isEmpty ? "Add from Catalog" : "Add Another Exercise")
                                    .font(.subheadline.bold())
                                    .foregroundStyle(Color.appAccent)
                                Spacer()
                                Text("\(ExerciseCatalogService.shared.exercises.count) exercises")
                                    .font(.caption2)
                                    .foregroundStyle(Color.appTextMuted)
                            }
                            .padding(12)
                            .background(Color.appSurface)
                            .clipShape(RoundedRectangle(cornerRadius: 10))
                            .overlay(
                                RoundedRectangle(cornerRadius: 10)
                                    .stroke(Color.appAccent.opacity(0.25), lineWidth: 1)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }

                // Color tag
                fieldSection("Color") {
                    HStack(spacing: 12) {
                        ForEach(colorOptions, id: \.self) { tag in
                            Circle()
                                .fill(Color.fromTag(tag))
                                .frame(width: 28, height: 28)
                                .overlay(Circle().stroke(Color.white, lineWidth: colorTag == tag ? 2 : 0))
                                .scaleEffect(colorTag == tag ? 1.15 : 1.0)
                                .onTapGesture {
                                    withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                                        colorTag = tag
                                    }
                                }
                        }
                        Spacer()
                    }
                }

                // Reminder
                fieldSection("Reminder") {
                    Toggle("Enable reminder", isOn: $enableReminder)
                        .tint(Color.appAccent)
                        .foregroundStyle(Color.white)
                    if enableReminder {
                        Picker("Remind me", selection: $reminderMinutes) {
                            Text("15 min before").tag(15)
                            Text("30 min before").tag(30)
                            Text("1 hour before").tag(60)
                            Text("2 hours before").tag(120)
                        }
                        .pickerStyle(.segmented)
                        .transition(.opacity.combined(with: .move(edge: .top)))
                    }
                }

                // Notes
                fieldSection("Notes") {
                    TextField("Notes (optional)", text: $notes, axis: .vertical)
                        .lineLimit(3...6)
                        .padding(12)
                        .background(Color.appSurface)
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                        .foregroundStyle(Color.white)
                }

                // Save button
                Button { saveEntry() } label: {
                    Text(editingEntry == nil ? "Add Workout" : "Save Changes")
                        .font(.headline)
                        .foregroundStyle(title.isEmpty ? Color.appTextMuted : Color.black)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(title.isEmpty ? Color.appSurfaceUp : Color.appAccent)
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                }
                .buttonStyle(.plain)
                .disabled(title.isEmpty)
            }
            .padding()
        }
        .background(Color.appBackground.ignoresSafeArea())
        .navigationTitle(editingEntry == nil ? "Add Workout" : "Edit Workout")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Cancel") { dismiss() }
                    .foregroundStyle(Color.appTextSecondary)
            }
        }
        .preferredColorScheme(.dark)
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
        .onAppear { prepopulate() }
        .sheet(isPresented: $showCatalogPicker) {
            ExerciseCatalogSheet(
                alreadyAddedNames: exercises,
                dismissOnAdd:      false,
                onAdd: { name in
                    if !exercises.contains(name) {
                        exercises.append(name)
                    }
                }
            )
            .presentationDetents([.large])
            .presentationDragIndicator(.visible)
        }
        .alert("Notifications Disabled", isPresented: $showPermissionAlert) {
            Button("Open Settings") {
                if let url = URL(string: UIApplication.openSettingsURLString) {
                    UIApplication.shared.open(url)
                }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Enable notifications in Settings to receive workout reminders.")
        }
    }

    // MARK: – Helpers

    @ViewBuilder
    private func fieldSection<Content: View>(_ label: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(label)
                .font(.caption.bold())
                .foregroundStyle(Color.appTextSecondary)
                .textCase(.uppercase)
            content()
        }
    }

    private func muscleColor(_ group: String) -> Color {
        switch group {
        case "upper": return Color(hex: "#3B82F6")
        case "lower": return Color(hex: "#F59E0B")
        case "core":  return Color(hex: "#8B5CF6")
        default:      return Color.appAccent
        }
    }

    private func prepopulate() {
        if let e = editingEntry {
            title           = e.title
            selectedDate    = e.date
            selectedTime    = e.date
            durationMinutes = e.durationMinutes
            exercises       = e.exercises
            colorTag        = e.colorTag
            notes           = e.notes
        } else {
            selectedDate = preselectedDate
            selectedTime = Calendar.current.date(
                bySettingHour: 7, minute: 0, second: 0, of: preselectedDate
            ) ?? preselectedDate
        }
    }

    private func saveEntry() {
        let cal        = Calendar.current
        var comps      = cal.dateComponents([.year, .month, .day], from: selectedDate)
        let timeComps  = cal.dateComponents([.hour, .minute], from: selectedTime)
        comps.hour     = timeComps.hour
        comps.minute   = timeComps.minute
        let finalDate  = cal.date(from: comps) ?? selectedDate

        var entry = WorkoutScheduleEntry(
            date:            finalDate,
            title:           title,
            exercises:       exercises,
            durationMinutes: durationMinutes,
            colorTag:        colorTag,
            notes:           notes
        )
        if let editing = editingEntry {
            entry.id                 = editing.id
            entry.isCompleted        = editing.isCompleted
            entry.completedSessionId = editing.completedSessionId
            scheduleStore.update(entry)
            NotificationService.shared.cancelReminder(for: entry.id)
        } else {
            scheduleStore.add(entry)
        }
        if enableReminder {
            Task {
                let granted = await NotificationService.shared.requestPermission()
                if granted {
                    NotificationService.shared.scheduleReminder(
                        for: entry, minutesBefore: reminderMinutes
                    )
                } else {
                    await MainActor.run { showPermissionAlert = true }
                }
            }
        }
        dismiss()
    }
}
