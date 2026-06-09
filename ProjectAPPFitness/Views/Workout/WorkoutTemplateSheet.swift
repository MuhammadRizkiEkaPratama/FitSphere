import SwiftUI

struct WorkoutTemplateSheet: View {
    @EnvironmentObject var scheduleStore: WorkoutScheduleStore
    @Environment(\.dismiss) private var dismiss
    var onSelect: ((WorkoutTemplate) -> Void)? = nil

    @State private var selectedCategory = "All"
    @State private var searchText       = ""

    private var filtered: [WorkoutTemplate] {
        let byCategory = WorkoutTemplateLibrary.templates(for: selectedCategory)
        if searchText.isEmpty { return byCategory }
        return byCategory.filter {
            $0.name.lowercased().contains(searchText.lowercased()) ||
            $0.description.lowercased().contains(searchText.lowercased())
        }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Search
                HStack(spacing: 10) {
                    Image(systemName: "magnifyingglass")
                        .foregroundStyle(Color.appTextSecondary)
                    TextField("Search templates...", text: $searchText)
                        .foregroundStyle(Color.white)
                }
                .padding(12)
                .background(Color.appSurface)
                .clipShape(RoundedRectangle(cornerRadius: 10))
                .padding(.horizontal)
                .padding(.top, 8)

                // Category filter chips
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(WorkoutTemplateLibrary.categories, id: \.self) { cat in
                            Button {
                                withAnimation(.spring(response: 0.3, dampingFraction: 0.75)) {
                                    selectedCategory = cat
                                }
                            } label: {
                                Text(cat)
                                    .font(.caption.bold())
                                    .foregroundStyle(
                                        selectedCategory == cat ? Color.black : Color.appTextSecondary
                                    )
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 7)
                                    .background(
                                        selectedCategory == cat ? Color.appAccent : Color.appSurface
                                    )
                                    .clipShape(Capsule())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal)
                    .padding(.vertical, 8)
                }

                // Template list
                ScrollView {
                    LazyVStack(spacing: 10) {
                        ForEach(filtered) { template in
                            TemplateCard(template: template) {
                                addTemplateToToday(template)
                                dismiss()
                            }
                        }
                    }
                    .padding(.horizontal)
                    .padding(.bottom, 20)
                }
            }
            .background(Color.appBackground.ignoresSafeArea())
            .navigationTitle("Workout Templates")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Cancel") { dismiss() }
                        .foregroundStyle(Color.appAccent)
                }
            }
            .preferredColorScheme(.dark)
        }
    }

    private func addTemplateToToday(_ template: WorkoutTemplate) {
        let calendar = Calendar.current
        let now = Date()
        let defaultTime = calendar.date(
            bySettingHour: 7, minute: 0, second: 0, of: now
        ) ?? now
        let entry = WorkoutScheduleEntry(
            date: defaultTime,
            title: template.name,
            exercises: template.exercises,
            durationMinutes: template.durationMinutes,
            colorTag: template.colorTag
        )
        scheduleStore.add(entry)
        onSelect?(template)
    }
}

// MARK: – Template card

private struct TemplateCard: View {
    let template: WorkoutTemplate
    var onAdd: () -> Void

    private var difficultyColor: Color {
        switch template.difficulty {
        case "Beginner":     return Color(hex: "#10B981")
        case "Intermediate": return Color(hex: "#F59E0B")
        case "Advanced":     return Color(hex: "#EF4444")
        default:             return Color.appTextSecondary
        }
    }

    private var categoryColor: Color {
        switch template.category {
        case "HIIT":     return Color(hex: "#EF4444")
        case "Cardio":   return Color(hex: "#10B981")
        case "Mobility": return Color(hex: "#3B82F6")
        case "Beginner": return Color(hex: "#10B981")
        default:         return Color(hex: "#8B5CF6")
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Header row
            HStack(spacing: 12) {
                ZStack {
                    Circle()
                        .fill(Color.fromTag(template.colorTag).opacity(0.15))
                        .frame(width: 44, height: 44)
                    Image(systemName: template.icon)
                        .font(.title3)
                        .foregroundStyle(Color.fromTag(template.colorTag))
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text(template.name)
                        .font(.subheadline.bold())
                        .foregroundStyle(Color.white)
                    HStack(spacing: 6) {
                        Text(template.category)
                            .font(.caption2.bold())
                            .foregroundStyle(categoryColor)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(categoryColor.opacity(0.15))
                            .clipShape(Capsule())
                        Text(template.difficulty)
                            .font(.caption2.bold())
                            .foregroundStyle(difficultyColor)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(difficultyColor.opacity(0.15))
                            .clipShape(Capsule())
                        Label("\(template.durationMinutes) min", systemImage: "clock")
                            .font(.caption2)
                            .foregroundStyle(Color.appTextSecondary)
                    }
                }
                Spacer()
            }

            Text(template.description)
                .font(.caption)
                .foregroundStyle(Color.appTextSecondary)

            Text(template.exercises.prefix(3).joined(separator: " · ")
                 + (template.exercises.count > 3 ? " +\(template.exercises.count - 3) more" : ""))
                .font(.caption2)
                .foregroundStyle(Color.appTextMuted)

            Button(action: onAdd) {
                HStack(spacing: 6) {
                    Image(systemName: "plus.circle.fill")
                    Text("Add to Today")
                        .font(.subheadline.bold())
                }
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
