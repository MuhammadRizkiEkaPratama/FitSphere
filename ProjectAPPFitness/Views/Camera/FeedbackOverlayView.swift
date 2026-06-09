import SwiftUI

struct FeedbackOverlayView: View {
    let feedbackText:       String
    let feedbackColor:      Color
    let repCount:           Int
    let exerciseName:       String
    let classifiedExercise: String
    let confidence:         Double
    let sessionActive:      Bool
    let elapsedTime:        String

    @State private var dotPulsing = false

    var body: some View {
        VStack(alignment: .leading) {

            // Top bar
            HStack(spacing: 8) {
                // Exercise name pill
                Text(exerciseName.capitalized)
                    .font(.subheadline.bold())
                    .foregroundStyle(Color.white)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Color.black.opacity(0.6))
                    .clipShape(Capsule())

                // ML / rule-based classification pill (shown when confidence is high)
                if confidence > 0.7 {
                    Text("✦ \(classifiedExercise)")
                        .font(.caption.bold())
                        .foregroundStyle(Color.appAccent)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(Color.black.opacity(0.7))
                        .overlay { Capsule().stroke(Color.appAccent, lineWidth: 1) }
                        .clipShape(Capsule())
                }

                Spacer()

                // Session timer (recording) or rep counter
                if sessionActive {
                    HStack(spacing: 6) {
                        Circle()
                            .fill(Color.red)
                            .frame(width: 8, height: 8)
                            .opacity(dotPulsing ? 1.0 : 0.3)
                            .animation(
                                .easeInOut(duration: 0.8).repeatForever(autoreverses: true),
                                value: dotPulsing
                            )
                            .onAppear    { dotPulsing = true  }
                            .onDisappear { dotPulsing = false }
                        Text(elapsedTime)
                            .font(.subheadline.bold().monospacedDigit())
                            .foregroundStyle(Color.appAccent)
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Color.black.opacity(0.6))
                    .clipShape(Capsule())
                } else {
                    Text("\(repCount) reps")
                        .font(.subheadline.bold())
                        .foregroundStyle(Color.appAccent)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(Color.black.opacity(0.6))
                        .clipShape(Capsule())
                }
            }

            Spacer()

            // Bottom feedback banner
            Text(feedbackText)
                .font(.title3)
                .fontWeight(.semibold)
                .foregroundStyle(Color.white)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
                .padding(12)
                .background(feedbackColor.opacity(0.85))
                .clipShape(RoundedRectangle(cornerRadius: 14))
        }
    }
}
