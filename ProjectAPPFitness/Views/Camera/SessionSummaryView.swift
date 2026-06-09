import SwiftUI

struct SessionSummaryView: View {
    let session:              ExerciseSession
    let classificationSource: String
    let onDismiss:            () -> Void
    @ObservedObject var store: SessionStore

    private let columns = [GridItem(.flexible()), GridItem(.flexible())]

    var body: some View {
        ZStack {
            Color.appBackground.ignoresSafeArea()

            ScrollView {
                VStack(spacing: 24) {

                    // Header
                    Text("Session Complete 🎉")
                        .font(.title2.weight(.semibold))
                        .foregroundStyle(Color.white)
                        .padding(.top, 32)

                    // Grade circle
                    ZStack {
                        Circle()
                            .strokeBorder(Color.appAccent, lineWidth: 3)
                            .frame(width: 100, height: 100)
                        Text(session.formGrade)
                            .font(.system(size: 60, weight: .bold))
                            .foregroundStyle(Color.appAccent)
                    }

                    // Stats grid
                    LazyVGrid(columns: columns, spacing: 12) {
                        StatCell(value: "\(session.repCount)",
                                 label: "Total Reps")
                        StatCell(value: session.durationFormatted,
                                 label: "Duration")
                        StatCell(value: "\(Int(session.averageFormScore * 100))%",
                                 label: "Form Score")
                        StatCell(value: session.exerciseName.capitalized,
                                 label: "Exercise")
                    }
                    .padding(.horizontal)

                    // Classification source badge
                    Text("Powered by \(classificationSource)")
                        .font(.caption)
                        .foregroundStyle(Color.appTextMuted)

                    // Action buttons
                    VStack(spacing: 12) {
                        Button {
                            store.save(session)
                            onDismiss()
                        } label: {
                            Text("Save & Done")
                                .font(.headline)
                                .foregroundStyle(Color.white)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 16)
                                .background(Color.appAccent)
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                        }

                        Button("Discard", action: onDismiss)
                            .font(.subheadline)
                            .foregroundStyle(Color.appTextMuted)
                    }
                    .padding(.horizontal)
                    .padding(.bottom, 32)
                }
            }
        }
        .preferredColorScheme(.dark)
    }
}

private struct StatCell: View {
    let value: String
    let label: String

    var body: some View {
        VStack(spacing: 6) {
            Text(value)
                .font(.title3.bold())
                .foregroundStyle(Color.white)
            Text(label)
                .font(.caption)
                .foregroundStyle(Color.appTextSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 16)
        .background(Color.appSurface)
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}
