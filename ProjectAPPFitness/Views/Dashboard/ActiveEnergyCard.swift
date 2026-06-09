import SwiftUI

struct ActiveEnergyCard: View {
    let activeEnergy: Double
    let basalEnergy: Double
    let steps: Int

    var body: some View {
        HStack(spacing: 0) {
            StatItem(value: "\(Int(activeEnergy)) kcal", label: "Active")
            Rectangle()
                .fill(Color.appSurfaceUp)
                .frame(width: 1, height: 40)
            StatItem(value: "\(Int(basalEnergy)) kcal", label: "Resting")
            Rectangle()
                .fill(Color.appSurfaceUp)
                .frame(width: 1, height: 40)
            StatItem(value: steps.formatted(), label: "Steps")
        }
        .padding(16)
        .background(Color.appSurface)
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }
}
// OwO
private struct StatItem: View {
    let value: String
    let label: String

    var body: some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.headline)
                .foregroundStyle(Color.white)
            Text(label)
                .font(.caption)
                .foregroundStyle(Color.appTextSecondary)
        }
        .frame(maxWidth: .infinity)
    }
}
