import SwiftUI

struct WorkoutCard: View {
    let exercise: WorkoutExercise
    var onFormCheck: (() -> Void)? = nil
    var onDelete:    (() -> Void)? = nil
    var onReplace:   ((String) -> Void)? = nil

    @State private var isExpanded      = false
    @State private var restSecondsLeft = 0
    @State private var restTimer:       Timer? = nil
    @State private var isResting        = false
    @State private var showReplaceSheet = false
    @State private var showDeleteAlert  = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Header — tap to expand / collapse
            Button {
                withAnimation(.spring(response: 0.35, dampingFraction: 0.75)) {
                    isExpanded.toggle()
                }
            } label: {
                HStack(alignment: .top, spacing: 12) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(exercise.name)
                            .font(.subheadline.bold())
                            .foregroundStyle(Color.white)
                        if !isExpanded, let notes = exercise.notes, !notes.isEmpty {
                            Text(notes)
                                .font(.caption)
                                .foregroundStyle(Color.appTextSecondary)
                                .lineLimit(1)
                        }
                    }
                    Spacer()
                    VStack(alignment: .trailing, spacing: 4) {
                        Text("\(exercise.sets) × \(exercise.reps)")
                            .font(.subheadline.bold())
                            .foregroundStyle(Color.appAccent)
                        Text("rest \(exercise.restSeconds)s")
                            .font(.caption)
                            .foregroundStyle(Color.appTextMuted)
                    }
                    Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                        .font(.caption)
                        .foregroundStyle(Color.appTextMuted)
                        .padding(.top, 2)
                }
            }
            .buttonStyle(.plain)

            // Expanded detail
            if isExpanded {
                Divider()
                    .background(Color.appSurfaceUp)
                    .padding(.vertical, 10)

                VStack(alignment: .leading, spacing: 10) {
                    if let notes = exercise.notes, !notes.isEmpty {
                        Text(notes)
                            .font(.subheadline)
                            .foregroundStyle(Color.appTextSecondary)
                    }

                    HStack(spacing: 6) {
                        Image(systemName: "timer")
                        Text("Rest \(exercise.restSeconds) seconds between sets")
                    }
                    .font(.caption)
                    .foregroundStyle(Color.appTextSecondary)

                    // Step-by-step instructions
                    if !exercise.instructions.isEmpty {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("How to perform")
                                .font(.caption.bold())
                                .foregroundStyle(Color.appTextSecondary)
                                .textCase(.uppercase)
                            ForEach(Array(exercise.instructions.enumerated()), id: \.offset) { i, step in
                                HStack(alignment: .top, spacing: 8) {
                                    Text("\(i + 1)")
                                        .font(.caption2.bold())
                                        .foregroundStyle(Color.appAccent)
                                        .frame(width: 16)
                                    Text(step)
                                        .font(.caption)
                                        .foregroundStyle(Color.appTextSecondary)
                                        .fixedSize(horizontal: false, vertical: true)
                                }
                            }
                        }
                        .padding(10)
                        .background(Color.appBackground)
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                    }

                    // Action buttons row
                    HStack(spacing: 8) {
                        // Rest countdown timer
                        Button {
                            startRestTimer()
                        } label: {
                            Label(
                                isResting ? "\(restSecondsLeft)s rest" : "Start Set",
                                systemImage: isResting ? "timer" : "play.fill"
                            )
                            .font(.caption.bold())
                            .foregroundStyle(isResting ? Color.appWarning : Color.white)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 7)
                            .background(isResting ? Color.appSurfaceUp : Color.appAccent)
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                        }
                        .buttonStyle(.plain)

                        if onFormCheck != nil {
                            Button {
                                onFormCheck?()
                            } label: {
                                Label("Form Check", systemImage: "camera.fill")
                                    .font(.caption.bold())
                                    .foregroundStyle(Color.appAccent)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 7)
                                    .background(Color.appAccentMuted)
                                    .clipShape(RoundedRectangle(cornerRadius: 8))
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    // Manage buttons row (only shown when callbacks provided)
                    if onDelete != nil || onReplace != nil {
                        HStack(spacing: 8) {
                            if onReplace != nil {
                                Button {
                                    showReplaceSheet = true
                                } label: {
                                    Label("Replace", systemImage: "arrow.left.arrow.right")
                                        .font(.caption.bold())
                                        .foregroundStyle(Color.appTextSecondary)
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 7)
                                        .background(Color.appSurfaceUp)
                                        .clipShape(RoundedRectangle(cornerRadius: 8))
                                }
                                .buttonStyle(.plain)
                            }
                            if onDelete != nil {
                                Button {
                                    showDeleteAlert = true
                                } label: {
                                    Label("Remove", systemImage: "trash")
                                        .font(.caption.bold())
                                        .foregroundStyle(Color.appDanger)
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 7)
                                        .background(Color.appDanger.opacity(0.12))
                                        .clipShape(RoundedRectangle(cornerRadius: 8))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .padding(14)
        .background(Color.appSurface)
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .animation(.spring(response: 0.35, dampingFraction: 0.75), value: isExpanded)
        .animation(.easeInOut(duration: 0.2), value: isResting)
        .animation(.easeInOut(duration: 0.2), value: restSecondsLeft)
        .accessibilityElement(children: .contain)
        .onDisappear {
            restTimer?.invalidate()
            restTimer = nil
            isResting = false
        }
        .sheet(isPresented: $showReplaceSheet) {
            ExerciseCatalogSheet(
                alreadyAddedNames: [],
                dismissOnAdd: true,
                onAdd: { name in
                    onReplace?(name)
                }
            )
            .presentationDetents([.large])
            .presentationDragIndicator(.visible)
        }
        .alert("Remove Exercise?", isPresented: $showDeleteAlert) {
            Button("Remove", role: .destructive) { onDelete?() }
            Button("Cancel",  role: .cancel)     {}
        } message: {
            Text("Remove \(exercise.name) from this plan?")
        }
    }

    // MARK: – Rest timer

    private func startRestTimer() {
        guard !isResting else { return }
        restSecondsLeft = exercise.restSeconds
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
