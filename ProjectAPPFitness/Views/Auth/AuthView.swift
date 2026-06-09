import SwiftUI

struct AuthView: View {
    @EnvironmentObject var authService: AuthService

    @State private var isLogin         = true
    @State private var email           = ""
    @State private var password        = ""
    @State private var confirmPassword = ""

    var body: some View {
        ZStack {
            Color.appBackground.ignoresSafeArea()

            ScrollView {
                VStack(spacing: 28) {

                    // Hero
                    VStack(spacing: 10) {
                        Image(systemName: "figure.run.circle.fill")
                            .font(.system(size: 72))
                            .foregroundStyle(Color.appAccent)
                        Text("FitSphere")
                            .font(.largeTitle.bold())
                            .foregroundStyle(Color.white)
                        Text("Your AI-powered fitness companion")
                            .font(.subheadline)
                            .foregroundStyle(Color.appTextSecondary)
                    }
                    .padding(.top, 64)

                    // Tab switcher
                    HStack(spacing: 0) {
                        tabButton("Sign In",  selected:  isLogin) { isLogin = true  }
                        tabButton("Sign Up",  selected: !isLogin) { isLogin = false }
                    }
                    .background(Color.appSurface)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .padding(.horizontal)

                    // Form
                    VStack(spacing: 12) {
                        AuthTextField(placeholder: "Email", text: $email)
                            .keyboardType(.emailAddress)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()

                        AuthSecureField(placeholder: "Password", text: $password)

                        if !isLogin {
                            AuthSecureField(placeholder: "Confirm Password", text: $confirmPassword)
                        }

                        if let err = authService.errorMessage {
                            Text(err)
                                .font(.caption)
                                .foregroundStyle(Color.appDanger)
                                .multilineTextAlignment(.center)
                                .padding(.horizontal)
                                .frame(maxWidth: .infinity)
                        }

                        Button {
                            Task {
                                if isLogin {
                                    await authService.signIn(email: email.trimmingCharacters(in: .whitespaces),
                                                            password: password)
                                } else {
                                    guard password == confirmPassword else {
                                        authService.errorMessage = "Passwords do not match."
                                        return
                                    }
                                    await authService.signUp(email: email.trimmingCharacters(in: .whitespaces),
                                                            password: password)
                                }
                            }
                        } label: {
                            ZStack {
                                if authService.isLoading {
                                    ProgressView().tint(.black)
                                } else {
                                    Text(isLogin ? "Sign In" : "Create Account")
                                        .font(.headline)
                                        .foregroundStyle(.black)
                                }
                            }
                            .frame(maxWidth: .infinity)
                            .frame(height: 50)
                            .background(Color.appAccent)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                        }
                        .disabled(authService.isLoading)
                        .padding(.horizontal)
                    }

                    // Divider
                    HStack {
                        Rectangle().frame(height: 1).foregroundStyle(Color.appSurface)
                        Text("or")
                            .font(.caption)
                            .foregroundStyle(Color.appTextMuted)
                            .padding(.horizontal, 8)
                        Rectangle().frame(height: 1).foregroundStyle(Color.appSurface)
                    }
                    .padding(.horizontal)

                    // Google Sign-In
                    Button {
                        Task { await authService.signInWithGoogle() }
                    } label: {
                        HStack(spacing: 10) {
                            Image(systemName: "globe")
                                .font(.title3)
                                .foregroundStyle(Color.white)
                            Text("Continue with Google")
                                .font(.headline)
                                .foregroundStyle(Color.white)
                        }
                        .frame(maxWidth: .infinity)
                        .frame(height: 50)
                        .background(Color.appSurface)
                        .overlay(
                            RoundedRectangle(cornerRadius: 12)
                                .stroke(Color.appTextMuted, lineWidth: 1)
                        )
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                    .disabled(authService.isLoading)
                    .padding(.horizontal)

                    Spacer(minLength: 40)
                }
            }
        }
        .preferredColorScheme(.dark)
        .onChange(of: isLogin) { _ in authService.errorMessage = nil }
    }

    private func tabButton(_ title: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.subheadline.bold())
                .foregroundStyle(selected ? Color.black : Color.appTextSecondary)
                .frame(maxWidth: .infinity)
                .frame(height: 40)
                .background(selected ? Color.appAccent : Color.clear)
                .clipShape(RoundedRectangle(cornerRadius: 10))
                .padding(4)
        }
        .buttonStyle(.plain)
        .animation(.easeInOut(duration: 0.2), value: selected)
    }
}

// MARK: – Sub-views

private struct AuthTextField: View {
    let placeholder: String
    @Binding var text: String

    var body: some View {
        TextField(placeholder, text: $text)
            .font(.body)
            .foregroundStyle(Color.white)
            .padding(14)
            .background(Color.appSurface)
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .padding(.horizontal)
    }
}

private struct AuthSecureField: View {
    let placeholder: String
    @Binding var text: String

    var body: some View {
        SecureField(placeholder, text: $text)
            .font(.body)
            .foregroundStyle(Color.white)
            .padding(14)
            .background(Color.appSurface)
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .padding(.horizontal)
    }
}
