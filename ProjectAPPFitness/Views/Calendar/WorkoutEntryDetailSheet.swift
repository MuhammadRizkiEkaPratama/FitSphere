import SwiftUI

struct WorkoutEntryDetailSheet: View {
    @EnvironmentObject var scheduleStore: WorkoutScheduleStore
    @Environment(\.dismiss) private var dismiss
    let entry: WorkoutScheduleEntry

    @State private var showEditSheet      = false
    @State private var showDeleteConfirm  = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {

                // Header
                HStack(spacing: 14) {
                    RoundedRectangle(cornerRadius: 3)
                        .fill(Color.fromTag(entry.colorTag))
                        .frame(width: 5, height: 56)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(entry.title)
                            .font(.title3.bold())
                            .foregroundStyle(Color.white)
                        Text(entry.date, style: .date)
                            .font(.subheadline)
                            .foregroundStyle(Color.appTextSecondary)
                    }
                    Spacer()
                    if entry.isCompleted {
                        Label("Done", systemImage: "checkmark.circle.fill")
                            .font(.caption.bold())
                            .foregroundStyle(Color.appAccent)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(Color.appAccentMuted)
                            .clipShape(Capsule())
                    }
                }

                // Time + duration
                HStack(spacing: 16) {
                    Label {
                        Text(entry.date, format: .dateTime.hour().minute())
                            .font(.subheadline)
                            .foregroundStyle(Color.appTextSecondary)
                    } icon: {
                        Image(systemName: "clock")
                            .foregroundStyle(Color.appAccent)
                    }
                    Label("\(entry.durationMinutes) min", systemImage: "timer")
                        .font(.subheadline)
                        .foregroundStyle(Color.appTextSecondary)
                }

                // Exercises
                if !entry.exercises.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("EXERCISES")
                            .font(.caption.bold())
                            .foregroundStyle(Color.appTextSecondary)
                        ForEach(entry.exercises, id: \.self) { ex in
                            HStack(spacing: 8) {
                                Image(systemName: entry.isCompleted
                                      ? "checkmark.circle.fill"
                                      : "checkmark.circle")
                                    .foregroundStyle(
                                        entry.isCompleted ? Color.appAccent : Color.appTextMuted
                                    )
                                Text(ex)
                                    .font(.subheadline)
                                    .foregroundStyle(Color.white)
                            }
                        }
                    }
                    .padding(14)
                    .background(Color.appSurface)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                }

                // Notes
                if !entry.notes.isEmpty {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("NOTES")
                            .font(.caption.bold())
                            .foregroundStyle(Color.appTextSecondary)
                        Text(entry.notes)
                            .font(.subheadline)
                            .foregroundStyle(Color.appTextSecondary)
                    }
                    .padding(14)
                    .background(Color.appSurface)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                }

                // Mark complete
                if !entry.isCompleted {
                    Button {
                        var updated = entry
                        updated.isCompleted = true
                        scheduleStore.update(updated)
                        NotificationService.shared.cancelReminder(for: entry.id)
                        dismiss()
                    } label: {
                        Label("Mark as Completed", systemImage: "checkmark.circle.fill")
                            .font(.headline)
                            .foregroundStyle(Color.black)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(Color.appAccent)
                            .clipShape(RoundedRectangle(cornerRadius: 14))
                    }
                    .buttonStyle(.plain)
                }

                // Edit + Delete
                HStack(spacing: 12) {
                    Button { showEditSheet = true } label: {
                        Label("Edit", systemImage: "pencil")
                            .font(.subheadline.bold())
                            .foregroundStyle(Color.appAccent)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(Color.appAccentMuted)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                    .buttonStyle(.plain)

                    Button(role: .destructive) {
                        showDeleteConfirm = true
                    } label: {
                        Label("Delete", systemImage: "trash")
                            .font(.subheadline.bold())
                            .foregroundStyle(Color.appDanger)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(Color.appDanger.opacity(0.15))
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(20)
        }
        .background(Color.appBackground.ignoresSafeArea())
        .preferredColorScheme(.dark)
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
        .confirmationDialog(
            "Delete this workout?",
            isPresented: $showDeleteConfirm,
            titleVisibility: .visible
        ) {
            Button("Delete", role: .destructive) {
                NotificationService.shared.cancelReminder(for: entry.id)
                scheduleStore.delete(id: entry.id)
                dismiss()
            }
            Button("Cancel", role: .cancel) {}
        }
        .sheet(isPresented: $showEditSheet) {
            NavigationStack {
                AddWorkoutSheet(editingEntry: entry, preselectedDate: entry.date)
            }
            .environmentObject(scheduleStore)
        }
    }
}
