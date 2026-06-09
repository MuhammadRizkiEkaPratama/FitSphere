import SwiftUI

extension View {

    @ViewBuilder
    func `if`<Content: View>(_ condition: Bool,
                              transform: (Self) -> Content) -> some View {
        if condition { transform(self) }
        else { self }
    }

    func fitSphereCard() -> some View {
        self
            .padding(16)
            .background(Color.appSurface)
            .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    func sectionLabel(_ text: String) -> some View {
        Text(text)
            .font(.caption.bold())
            .foregroundStyle(Color.appTextSecondary)
            .textCase(.uppercase)
            .tracking(0.5)
    }

    func accentBadge(_ text: String) -> some View {
        Text(text)
            .font(.caption2)
            .fontWeight(.semibold)
            .foregroundStyle(Color.appAccent)
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(Color.appAccentMuted)
            .clipShape(Capsule())
    }
}

extension String {
    var gradeColor: Color {
        switch self {
        case "A": return Color.appAccent
        case "B": return Color(hex: "#3B82F6")
        case "C": return Color(hex: "#F59E0B")
        default:  return Color(hex: "#EF4444")
        }
    }
}
