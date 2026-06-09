import SwiftUI

struct EmptyStateView: View {
    let icon: String
    let title: String
    let subtitle: String
    var buttonTitle: String? = nil
    var action: (() -> Void)? = nil

    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: icon)
                .font(.system(size: 60))
                .foregroundStyle(Color.appTextMuted)
            Text(title)
                .font(.headline)
                .foregroundStyle(Color.white)
            Text(subtitle)
                .font(.subheadline)
                .foregroundStyle(Color.appTextSecondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)
            if let buttonTitle, let action {
                Button(buttonTitle, action: action)
                    .font(.subheadline.bold())
                    .foregroundStyle(Color.appAccent)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 10)
                    .background(Color.appAccentMuted)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
