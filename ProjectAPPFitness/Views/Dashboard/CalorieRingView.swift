import SwiftUI

struct CalorieRingView: View {
    let progress: Double
    let burned: Double
    let goal: Int
    let ringColor: Color

    var body: some View {
        ZStack {
            Circle()
                .trim(from: 0, to: 1)
                .stroke(
                    Color.appSurfaceUp,
                    style: StrokeStyle(lineWidth: 14, lineCap: .round)
                )
            Circle()
                .trim(from: 0, to: CGFloat(progress))
                .stroke(
                    ringColor,
                    style: StrokeStyle(lineWidth: 14, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
                .animation(.easeInOut(duration: 1.2), value: progress)
            VStack(spacing: 4) {
                Text("\(Int(burned))")
                    .font(.system(size: 22, weight: .semibold))
                    .foregroundStyle(Color.white)
                Text("kcal burned")
                    .font(.caption)
                    .foregroundStyle(Color.appTextSecondary)
            }
        }
        .frame(width: 140, height: 140)
    }
}
