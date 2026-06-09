import SwiftUI

extension Color {
    static let appBackground    = Color(hex: "#0F0F0F")
    static let appSurface       = Color(hex: "#1A1A1A")
    static let appSurfaceUp     = Color(hex: "#242424")
    static let appAccent        = Color(hex: "#10B981")
    static let appAccentMuted   = Color(hex: "#065F46")
    static let appTextPrimary   = Color.white
    static let appTextSecondary = Color(hex: "#9CA3AF")
    static let appTextMuted     = Color(hex: "#4B5563")
    static let appDanger        = Color(hex: "#EF4444")
    static let appWarning       = Color(hex: "#F59E0B")
}

extension Color {
    static func fromTag(_ tag: String) -> Color {
        switch tag {
        case "blue":   return Color(hex: "#3B82F6")
        case "orange": return Color(hex: "#F59E0B")
        case "purple": return Color(hex: "#8B5CF6")
        default:       return Color.appAccent
        }
    }
}

extension Color {
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let r = Double((int >> 16) & 0xFF) / 255
        let g = Double((int >> 8)  & 0xFF) / 255
        let b = Double(int         & 0xFF) / 255
        self.init(red: r, green: g, blue: b)
    }
}
