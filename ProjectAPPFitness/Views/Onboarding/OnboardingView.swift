import SwiftUI

struct OnboardingView: View {
    @State private var currentPage = 0

    var body: some View {
        ZStack {
            Color.appBackground.ignoresSafeArea()
            TabView(selection: $currentPage) {
                WelcomeScreen(currentPage: $currentPage).tag(0)
                FeaturesScreen(currentPage: $currentPage).tag(1)
                SetupScreen().tag(2)
            }
            .tabViewStyle(PageTabViewStyle(indexDisplayMode: .always))
        }
    }
}

// MARK: – Screen 1: Welcome

private struct WelcomeScreen: View {
    @Binding var currentPage: Int
    @State private var pulse = false

    var body: some View {
        VStack(spacing: 24) {
            Spacer()

            Image(systemName: "figure.run")
                .font(.system(size: 80))
                .foregroundStyle(Color.appAccent)
                .scaleEffect(pulse ? 1.08 : 1.0)
                .animation(.easeInOut(duration: 2).repeatForever(autoreverses: true), value: pulse)
                .onAppear { pulse = true }

            Text("Welcome to FitSphere")
                .font(.largeTitle.bold())
                .foregroundStyle(Color.appTextPrimary)
                .multilineTextAlignment(.center)

            Text("Personalized Fitness Coaching with AI-Powered Workouts")
                .font(.body)
                .foregroundStyle(Color.appTextSecondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)

            Spacer()

            Button("Get Started") { withAnimation { currentPage = 1 } }
                .buttonStyle(AccentButtonStyle())
                .padding(.horizontal, 24)
                .accessibilityLabel("Get Started")

            Text("Version 1.0 · iOS 16+")
                .font(.caption2)
                .foregroundStyle(Color.appTextMuted)
                .padding(.bottom, 48)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.appBackground)
    }
}

// MARK: – Screen 2: Features

private struct FeaturesScreen: View {
    @Binding var currentPage: Int
    @State private var appeared = false

    private let features: [(icon: String, title: String, desc: String)] = [
        ("heart.fill",  "Track Your Health", "Syncs with Apple Health to monitor calories and activity"),
        ("sparkles",    "AI Coach",           "Get personalized workout plans powered by AI"),
        ("camera.fill", "Form Feedback",      "Real-time exercise form analysis using your camera"),
    ]

    var body: some View {
        VStack(spacing: 32) {
            Spacer()

            ForEach(Array(features.enumerated()), id: \.offset) { index, feature in
                HStack(alignment: .top, spacing: 0) {
                    RoundedRectangle(cornerRadius: 1)
                        .fill(Color.appAccent)
                        .frame(width: 2, height: 36)
                        .padding(.trailing, 14)

                    Image(systemName: feature.icon)
                        .font(.title2)
                        .foregroundStyle(Color.appAccent)
                        .frame(width: 32)

                    VStack(alignment: .leading, spacing: 4) {
                        Text(feature.title)
                            .font(.headline)
                            .foregroundStyle(Color.appTextPrimary)
                        Text(feature.desc)
                            .font(.subheadline)
                            .foregroundStyle(Color.appTextSecondary)
                    }
                    Spacer()
                }
                .padding(.horizontal, 32)
                .opacity(appeared ? 1 : 0)
                .offset(x: appeared ? 0 : -20)
                .animation(.easeOut(duration: 0.4).delay(Double(index) * 0.1), value: appeared)
            }

            Spacer()

            Button("Continue") { withAnimation { currentPage = 2 } }
                .buttonStyle(AccentButtonStyle())
                .padding(.horizontal, 24)
                .padding(.bottom, 48)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.appBackground)
        .onAppear { appeared = true }
        .onDisappear { appeared = false }
    }
}

// MARK: – Screen 3: Setup

private struct SetupScreen: View {
    @EnvironmentObject var profile: UserProfile

    @State private var weightText       = ""
    @State private var heightText       = ""
    @State private var targetWeightText = ""

    private let goalOptions     = ["weight_loss", "muscle_gain", "general_fitness", "endurance"]
    private let levelOptions    = ["beginner", "intermediate", "advanced"]
    private let activityOptions = ["sedentary", "lightly_active", "moderately_active", "very_active"]
    private let timeOptions     = ["morning", "afternoon", "evening"]
    private let genderOptions   = ["male", "female", "other"]

    private var isValid: Bool { !profile.name.trimmingCharacters(in: .whitespaces).isEmpty }

    private func activityLabel(_ a: String) -> String {
        switch a {
        case "sedentary":         return "Sedentary (little or no exercise)"
        case "lightly_active":    return "Lightly Active (1–3 days/wk)"
        case "moderately_active": return "Moderately Active (3–5 days/wk)"
        case "very_active":       return "Very Active (6–7 days/wk)"
        default:                  return a
        }
    }

    private var bmiPreview: String {
        let w = Double(weightText) ?? profile.weightKg
        let h = Double(heightText) ?? profile.heightCm
        guard h > 0, w > 0 else { return "--" }
        let bmi = w / ((h / 100) * (h / 100))
        return String(format: "%.1f", bmi)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                Text("Set up your profile")
                    .font(.title.bold())
                    .foregroundStyle(Color.appTextPrimary)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.top, 32)
                    .padding(.bottom, 20)

                // ── Section: Personal ──────────────────────────
                sectionLabel("Personal Info")

                Group {
                    formField("Full Name") {
                        TextField("Your name", text: $profile.name)
                            .textInputField()
                    }

                    formField("Gender") {
                        HStack(spacing: 0) {
                            ForEach(genderOptions, id: \.self) { g in
                                Button {
                                    profile.gender = g
                                } label: {
                                    Text(g.capitalized)
                                        .font(.subheadline.bold())
                                        .foregroundStyle(profile.gender == g ? .black : Color.appTextSecondary)
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 10)
                                        .background(profile.gender == g ? Color.appAccent : Color.appSurface)
                                }
                                .buttonStyle(.plain)
                                if g != genderOptions.last {
                                    Divider().background(Color.appTextMuted)
                                }
                            }
                        }
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                        .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color.appSurfaceUp, lineWidth: 1))
                    }

                    formField("Age") {
                        Stepper("\(profile.age) years old", value: $profile.age, in: 18...80)
                            .foregroundStyle(Color.white)
                            .padding(12)
                            .background(Color.appSurface)
                            .clipShape(RoundedRectangle(cornerRadius: 10))
                    }
                }
                .padding(.horizontal, 24)

                // ── Section: Body ──────────────────────────────
                sectionLabel("Body Measurements")

                Group {
                    formField("Current Weight (kg)") {
                        TextField("e.g. 70", text: $weightText)
                            .textInputField()
                            .keyboardType(.decimalPad)
                            .onChange(of: weightText) { if let v = Double($0) { profile.weightKg = v } }
                    }

                    formField("Target Weight (kg) — optional") {
                        TextField("e.g. 65", text: $targetWeightText)
                            .textInputField()
                            .keyboardType(.decimalPad)
                            .onChange(of: targetWeightText) {
                                if let v = Double($0) { profile.targetWeightKg = v }
                                else if $0.isEmpty    { profile.targetWeightKg = 0 }
                            }
                    }

                    formField("Height (cm)") {
                        TextField("e.g. 170", text: $heightText)
                            .textInputField()
                            .keyboardType(.decimalPad)
                            .onChange(of: heightText) { if let v = Double($0) { profile.heightCm = v } }
                    }

                    if !weightText.isEmpty && !heightText.isEmpty {
                        HStack(spacing: 8) {
                            Image(systemName: "person.fill")
                                .font(.caption)
                                .foregroundStyle(Color.appTextMuted)
                            Text("Estimated BMI: \(bmiPreview)")
                                .font(.caption)
                                .foregroundStyle(Color.appTextSecondary)
                        }
                        .padding(.horizontal, 4)
                    }
                }
                .padding(.horizontal, 24)

                // ── Section: Fitness ───────────────────────────
                sectionLabel("Fitness Profile")

                Group {
                    formField("Fitness Goal") {
                        Picker("Fitness Goal", selection: $profile.fitnessGoal) {
                            ForEach(goalOptions, id: \.self) {
                                Text($0.replacing("_", with: " ").capitalized).tag($0)
                            }
                        }
                        .pickerStyle(.menu)
                        .tint(.appAccent)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(12)
                        .background(Color.appSurface)
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                    }

                    formField("Fitness Level") {
                        Picker("Fitness Level", selection: $profile.fitnessLevel) {
                            ForEach(levelOptions, id: \.self) {
                                Text($0.capitalized).tag($0)
                            }
                        }
                        .pickerStyle(.menu)
                        .tint(.appAccent)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(12)
                        .background(Color.appSurface)
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                    }

                    formField("Activity Level") {
                        Picker("Activity Level", selection: $profile.activityLevel) {
                            ForEach(activityOptions, id: \.self) {
                                Text(activityLabel($0)).tag($0)
                            }
                        }
                        .pickerStyle(.menu)
                        .tint(.appAccent)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(12)
                        .background(Color.appSurface)
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                    }

                    formField("Workouts per Week") {
                        Stepper("\(profile.workoutsPerWeek) days/week",
                                value: $profile.workoutsPerWeek, in: 1...7)
                            .foregroundStyle(Color.white)
                            .padding(12)
                            .background(Color.appSurface)
                            .clipShape(RoundedRectangle(cornerRadius: 10))
                    }

                    formField("Preferred Workout Time") {
                        Picker("Preferred Time", selection: $profile.preferredWorkoutTime) {
                            ForEach(timeOptions, id: \.self) {
                                Text($0.capitalized).tag($0)
                            }
                        }
                        .pickerStyle(.segmented)
                    }

                    formField("Daily Calorie Goal") {
                        Stepper("\(profile.dailyCalorieGoal) kcal/day",
                                value: $profile.dailyCalorieGoal, in: 1200...4000, step: 50)
                            .foregroundStyle(Color.white)
                            .padding(12)
                            .background(Color.appSurface)
                            .clipShape(RoundedRectangle(cornerRadius: 10))
                    }
                }
                .padding(.horizontal, 24)

                Button("Start My Journey") {
                    profile.hasCompletedOnboarding = true
                }
                .buttonStyle(AccentButtonStyle())
                .disabled(!isValid)
                .opacity(isValid ? 1 : 0.5)
                .padding(.horizontal, 24)
                .padding(.top, 16)
                .padding(.bottom, 48)
            }
        }
        .background(Color.appBackground.ignoresSafeArea())
        .onAppear {
            weightText = profile.weightKg > 0
                ? String(format: "%.1f", profile.weightKg) : ""
            heightText = profile.heightCm > 0
                ? String(format: "%.0f", profile.heightCm) : ""
            targetWeightText = profile.targetWeightKg > 0
                ? String(format: "%.1f", profile.targetWeightKg) : ""
        }
    }

    private func sectionLabel(_ text: String) -> some View {
        Text(text)
            .font(.caption.bold())
            .foregroundStyle(Color.appTextSecondary)
            .textCase(.uppercase)
            .tracking(0.5)
            .padding(.horizontal, 24)
            .padding(.top, 20)
            .padding(.bottom, 8)
    }

    private func formField<Content: View>(_ label: String,
                                          @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label)
                .font(.caption)
                .foregroundStyle(Color.appTextMuted)
            content()
        }
        .padding(.bottom, 4)
    }
}

// MARK: – Shared helpers

private extension TextField {
    func textInputField() -> some View {
        self
            .foregroundStyle(Color.white)
            .padding(12)
            .background(Color.appSurface)
            .clipShape(RoundedRectangle(cornerRadius: 10))
    }
}

// MARK: – Shared button style

struct AccentButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(Color.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(Color.appAccent)
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .opacity(configuration.isPressed ? 0.8 : 1)
    }
}
