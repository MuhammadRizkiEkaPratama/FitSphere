import SwiftUI

struct ExerciseCatalogSheet: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var catalogService: ExerciseCatalogService

    var alreadyAddedNames: [String] = []
    var dismissOnAdd: Bool          = true
    var onAdd: (String) -> Void

    @State private var selectedFilter = "all"
    @State private var searchText     = ""

    private var filtered: [CatalogExercise] {
        let source  = catalogService.exercises
        let byGroup = selectedFilter == "all"
            ? source
            : source.filter { $0.muscleGroup == selectedFilter }
        if searchText.isEmpty { return byGroup }
        return byGroup.filter {
            $0.name.lowercased().contains(searchText.lowercased())
        }
    }

    private var alreadyAdded: Set<String> {
        Set(alreadyAddedNames.map { $0.lowercased() })
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {

                // Search bar
                HStack(spacing: 10) {
                    Image(systemName: "magnifyingglass")
                        .foregroundStyle(Color.appTextSecondary)
                    TextField("Search exercises...", text: $searchText)
                        .foregroundStyle(Color.white)
                }
                .padding(12)
                .background(Color.appSurface)
                .clipShape(RoundedRectangle(cornerRadius: 10))
                .padding(.horizontal)
                .padding(.top, 8)

                // Filter chips
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(["all", "upper", "lower", "core", "full"], id: \.self) { f in
                            Button {
                                withAnimation(.spring(response: 0.3, dampingFraction: 0.75)) {
                                    selectedFilter = f
                                }
                            } label: {
                                Text(f == "all"   ? "All" :
                                     f == "upper" ? "Upper Body" :
                                     f == "lower" ? "Lower Body" :
                                     f == "core"  ? "Core" : "Full Body")
                                    .font(.caption.bold())
                                    .foregroundStyle(selectedFilter == f ? Color.black : Color.appTextSecondary)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 7)
                                    .background(selectedFilter == f ? Color.appAccent : Color.appSurface)
                                    .clipShape(Capsule())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal)
                    .padding(.vertical, 8)
                }

                // Exercise list
                ScrollView {
                    LazyVStack(spacing: 8) {
                        if catalogService.isLoading {
                            HStack(spacing: 10) {
                                ProgressView().scaleEffect(0.8)
                                Text("Loading exercises from API...")
                                    .font(.caption)
                                    .foregroundStyle(Color.appTextSecondary)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(12)
                        } else if filtered.isEmpty {
                            VStack(spacing: 14) {
                                Image(systemName: catalogService.lastError != nil
                                      ? "exclamationmark.triangle.fill"
                                      : "dumbbell")
                                    .font(.system(size: 36))
                                    .foregroundStyle(catalogService.lastError != nil
                                                     ? Color.appWarning : Color.appTextMuted)
                                if let err = catalogService.lastError {
                                    Text(err)
                                        .font(.caption)
                                        .foregroundStyle(Color.appTextSecondary)
                                        .multilineTextAlignment(.center)
                                        .padding(.horizontal, 24)
                                } else {
                                    Text("No exercises found")
                                        .font(.subheadline.bold())
                                        .foregroundStyle(Color.appTextSecondary)
                                }
                                Button {
                                    Task { await catalogService.fetchAll() }
                                } label: {
                                    Label("Retry", systemImage: "arrow.clockwise")
                                        .font(.subheadline.bold())
                                        .foregroundStyle(Color.white)
                                        .padding(.horizontal, 20)
                                        .padding(.vertical, 10)
                                        .background(Color.appAccent)
                                        .clipShape(Capsule())
                                }
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 40)
                        }
                        ForEach(filtered) { exercise in
                            let added = alreadyAdded.contains(exercise.name.lowercased())
                            HStack(spacing: 12) {
                                Image(systemName: exercise.icon)
                                    .font(.title3)
                                    .foregroundStyle(muscleColor(exercise.muscleGroup))
                                    .frame(width: 36)

                                VStack(alignment: .leading, spacing: 2) {
                                    Text(exercise.name)
                                        .font(.subheadline.bold())
                                        .foregroundStyle(Color.white)
                                    HStack(spacing: 6) {
                                        Text(exercise.muscleGroup.capitalized)
                                            .font(.caption2)
                                            .foregroundStyle(muscleColor(exercise.muscleGroup))
                                        if exercise.poseDetectable {
                                            Label("Form Check", systemImage: "camera.fill")
                                                .font(.caption2)
                                                .foregroundStyle(Color.appAccent)
                                        }
                                    }
                                }

                                Spacer()

                                Button {
                                    if !added {
                                        onAdd(exercise.name)
                                        if dismissOnAdd { dismiss() }
                                    }
                                } label: {
                                    Image(systemName: added ? "checkmark.circle.fill" : "plus.circle.fill")
                                        .font(.title3)
                                        .foregroundStyle(added ? Color.appTextMuted : Color.appAccent)
                                }
                                .buttonStyle(.plain)
                                .disabled(added)
                            }
                            .padding(12)
                            .background(Color.appSurface)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                        }
                    }
                    .padding(.horizontal)
                    .padding(.bottom, 20)
                }
            }
            .background(Color.appBackground.ignoresSafeArea())
            .navigationTitle("Exercise Catalog")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button {
                        Task { await catalogService.fetchAll() }
                    } label: {
                        Image(systemName: "arrow.clockwise")
                            .foregroundStyle(Color.appAccent)
                    }
                    .disabled(catalogService.isLoading)
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") { dismiss() }
                        .foregroundStyle(Color.appAccent)
                }
            }
            .preferredColorScheme(.dark)
            .task {
                if catalogService.exercises.isEmpty {
                    await catalogService.fetchAll()
                }
            }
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
}
