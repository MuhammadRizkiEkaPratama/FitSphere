import SwiftUI

struct ProfileView: View {
    @EnvironmentObject var profile:     UserProfile
    @EnvironmentObject var store:       SessionStore
    @EnvironmentObject var authService: AuthService
    @State private var showPrivacySheet     = false
    @State private var showResetConfirm     = false
    @State private var showEditProfileSheet = false
    @State private var showSignOutConfirm   = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    headerCard
                    accountCard
                    personalInfoCard
                    bodyMetricsCard
                    fitnessSettingsCard
                    recentSessionsCard
                    appCard
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 32)
            }
            .background(Color.appBackground.ignoresSafeArea())
            .navigationTitle("Profile")
            .navigationBarTitleDisplayMode(.large)
            .onAppear { store.load() }
            .sheet(isPresented: $showPrivacySheet) { PrivacySheet() }
            .sheet(isPresented: $showEditProfileSheet) {
                EditProfileSheet()
                    .environmentObject(profile)
                    .presentationDetents([.large])
                    .preferredColorScheme(.dark)
            }
            .confirmationDialog(
                "Reset Onboarding?",
                isPresented: $showResetConfirm,
                titleVisibility: .visible
            ) {
                Button("Reset", role: .destructive) { profile.hasCompletedOnboarding = false }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("This will return you to the onboarding flow.")
            }
        }
    }

    // MARK: – Header

    private var headerCard: some View {
        HStack(spacing: 16) {
            ZStack {
                Circle()
                    .fill(Color.appAccentMuted)
                    .frame(width: 56, height: 56)
                Text(profile.name.prefix(1).uppercased().isEmpty
                     ? "?" : String(profile.name.prefix(1).uppercased()))
                    .font(.system(size: 24, weight: .semibold))
                    .foregroundStyle(Color.appAccent)
            }
            VStack(alignment: .leading, spacing: 4) {
                Text(profile.name.isEmpty ? "Your Name" : profile.name)
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(Color.white)
                Text(profile.fitnessGoal.replacing("_", with: " ").capitalized)
                    .font(.caption2.bold())
                    .foregroundStyle(Color.appAccent)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Color.appAccentMuted)
                    .clipShape(Capsule())
            }
            Spacer()
            Button { showEditProfileSheet = true } label: {
                Image(systemName: "pencil")
                    .font(.subheadline)
                    .foregroundStyle(Color.appAccent)
                    .padding(8)
                    .background(Color.appAccentMuted)
                    .clipShape(Circle())
            }
        }
        .fitSphereCard()
    }

    // MARK: – Account (Firebase)

    private var accountCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionHeader("Account")

            let email = authService.currentUser?.email ?? profile.email
            InfoRow(label: "Email", value: email.isEmpty ? "—" : email)

            Divider().background(Color.appTextMuted)

            if let joined = profile.joinDate {
                InfoRow(
                    label: "Member since",
                    value: joined.formatted(date: .abbreviated, time: .omitted)
                )
                Divider().background(Color.appTextMuted)
            }

            if let uid = authService.currentUser?.uid {
                InfoRow(label: "Account ID", value: String(uid.prefix(12)) + "…")
            }
        }
        .fitSphereCard()
    }

    // MARK: – Personal Info

    private var personalInfoCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionHeader("Personal Info")

            InfoRow(label: "Gender",
                    value: profile.gender.capitalized)
            Divider().background(Color.appTextMuted)
            InfoRow(label: "Age",
                    value: "\(profile.age) yrs")
            Divider().background(Color.appTextMuted)
            InfoRow(label: "Height",
                    value: String(format: "%.0f cm", profile.heightCm))
            Divider().background(Color.appTextMuted)
            InfoRow(label: "Current Weight",
                    value: String(format: "%.1f kg", profile.weightKg))
            if profile.targetWeightKg > 0 {
                Divider().background(Color.appTextMuted)
                HStack {
                    Text("Target Weight")
                        .font(.subheadline)
                        .foregroundStyle(Color.appTextSecondary)
                    Spacer()
                    VStack(alignment: .trailing, spacing: 2) {
                        Text(String(format: "%.1f kg", profile.targetWeightKg))
                            .font(.subheadline)
                            .foregroundStyle(Color.white)
                        let diff = profile.weightToGoal
                        if diff != 0 {
                            Text(diff > 0
                                 ? String(format: "%.1f kg to lose", diff)
                                 : String(format: "%.1f kg to gain", abs(diff)))
                                .font(.caption2)
                                .foregroundStyle(diff > 0 ? Color.appWarning : Color.appAccent)
                        }
                    }
                }
            }
        }
        .fitSphereCard()
    }

    // MARK: – Body Metrics (Computed)

    private var bodyMetricsCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionHeader("Body Metrics")

            HStack(spacing: 0) {
                metricPill(
                    value: String(format: "%.1f", profile.bmi),
                    label: "BMI",
                    sub: profile.bmiCategory,
                    color: profile.bmiColor
                )
                Divider().background(Color.appSurfaceUp).frame(height: 50)
                metricPill(
                    value: "\(Int(profile.bmr))",
                    label: "BMR",
                    sub: "kcal/day",
                    color: Color(hex: "#3B82F6")
                )
                Divider().background(Color.appSurfaceUp).frame(height: 50)
                metricPill(
                    value: "\(profile.tdee)",
                    label: "TDEE",
                    sub: "kcal/day",
                    color: Color.appAccent
                )
            }
            .background(Color.appSurface)
            .clipShape(RoundedRectangle(cornerRadius: 12))

            Text("BMR = Basal Metabolic Rate · TDEE = Total Daily Energy Expenditure")
                .font(.caption2)
                .foregroundStyle(Color.appTextMuted)
        }
        .fitSphereCard()
    }

    private func metricPill(value: String, label: String,
                             sub: String, color: Color) -> some View {
        VStack(spacing: 3) {
            Text(value)
                .font(.headline.bold())
                .foregroundStyle(color)
            Text(label)
                .font(.caption2.bold())
                .foregroundStyle(Color.appTextSecondary)
            Text(sub)
                .font(.caption2)
                .foregroundStyle(Color.appTextMuted)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
    }

    // MARK: – Fitness Settings

    private var fitnessSettingsCard: some View {
        let goalOptions     = ["weight_loss", "muscle_gain", "general_fitness", "endurance"]
        let levelOptions    = ["beginner", "intermediate", "advanced"]
        let activityOptions = ["sedentary", "lightly_active", "moderately_active", "very_active"]
        let timeOptions     = ["morning", "afternoon", "evening"]

        return VStack(alignment: .leading, spacing: 12) {
            sectionHeader("Fitness Settings")

            VStack(spacing: 0) {
                Stepper(
                    "Calorie Goal: \(profile.dailyCalorieGoal) kcal",
                    value: $profile.dailyCalorieGoal,
                    in: 1200...4000, step: 50
                )
                .font(.subheadline)
                .foregroundStyle(Color.appTextPrimary)

                dividerRow()

                pickerRow("Fitness Goal", selection: $profile.fitnessGoal,
                          options: goalOptions) { $0.replacing("_", with: " ").capitalized }

                dividerRow()

                pickerRow("Fitness Level", selection: $profile.fitnessLevel,
                          options: levelOptions) { $0.capitalized }

                // Group keeps the VStack under Swift 5.8's 10-view @ViewBuilder limit
                Group {
                    dividerRow()

                    pickerRow("Activity Level", selection: $profile.activityLevel,
                              options: activityOptions) { activityLabel($0) }

                    dividerRow()

                    Stepper(
                        "Workouts/week: \(profile.workoutsPerWeek) days",
                        value: $profile.workoutsPerWeek, in: 1...7
                    )
                    .font(.subheadline)
                    .foregroundStyle(Color.appTextPrimary)

                    dividerRow()

                    pickerRow("Workout Time", selection: $profile.preferredWorkoutTime,
                              options: timeOptions) { $0.capitalized }
                }
            }
        }
        .fitSphereCard()
    }

    private func pickerRow<T: Hashable>(
        _ label: String,
        selection: Binding<T>,
        options: [T],
        displayLabel: @escaping (T) -> String
    ) -> some View {
        HStack {
            Text(label)
                .font(.subheadline)
                .foregroundStyle(Color.appTextSecondary)
            Spacer()
            Picker(label, selection: selection) {
                ForEach(options, id: \.self) { opt in
                    Text(displayLabel(opt)).tag(opt)
                }
            }
            .pickerStyle(.menu)
            .tint(.appAccent)
        }
    }

    private func dividerRow() -> some View {
        Divider().background(Color.appTextMuted).padding(.vertical, 8)
    }

    private func activityLabel(_ a: String) -> String {
        switch a {
        case "sedentary":         return "Sedentary"
        case "lightly_active":    return "Lightly Active"
        case "moderately_active": return "Moderately Active"
        case "very_active":       return "Very Active"
        default:                  return a.replacing("_", with: " ").capitalized
        }
    }

    // MARK: – Recent Sessions

    private var recentSessionsCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                sectionHeader("Recent Sessions")
                Spacer()
                NavigationLink("See all", destination: SessionHistoryView().environmentObject(store))
                    .font(.caption.bold())
                    .foregroundStyle(Color.appAccent)
            }

            if store.sessions.isEmpty {
                Text("No sessions yet. Start a workout!")
                    .font(.subheadline)
                    .foregroundStyle(Color.appTextMuted)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.vertical, 8)
            } else {
                ForEach(store.sessions.prefix(3)) { session in
                    NavigationLink(destination: SessionHistoryView().environmentObject(store)) {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(session.exerciseName.capitalized)
                                    .font(.subheadline.weight(.medium))
                                    .foregroundStyle(Color.white)
                                Text(session.date.formatted(date: .abbreviated, time: .omitted))
                                    .font(.caption)
                                    .foregroundStyle(Color.appTextSecondary)
                            }
                            Spacer()
                            Text("\(session.repCount) reps")
                                .font(.caption)
                                .foregroundStyle(Color.appTextSecondary)
                            MiniGradeBadge(grade: session.formGrade)
                        }
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .fitSphereCard()
    }

    // MARK: – App

    private var appCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionHeader("App")

            let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
            let build   = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
            InfoRow(label: "Version", value: "FitSphere \(version) (Build \(build))")

            Divider().background(Color.appTextMuted)

            Button { showPrivacySheet = true } label: {
                HStack {
                    Text("Privacy Policy")
                        .font(.subheadline)
                        .foregroundStyle(Color.appTextPrimary)
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.caption)
                        .foregroundStyle(Color.appTextMuted)
                }
            }

            Divider().background(Color.appTextMuted)

            Button("Reset Onboarding") { showResetConfirm = true }
                .font(.subheadline)
                .foregroundStyle(Color.appDanger)
                .frame(maxWidth: .infinity, alignment: .leading)

            Divider().background(Color.appTextMuted)

            Button("Sign Out") { showSignOutConfirm = true }
                .font(.subheadline.bold())
                .foregroundStyle(Color.appDanger)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .fitSphereCard()
        .confirmationDialog(
            "Sign Out?",
            isPresented: $showSignOutConfirm,
            titleVisibility: .visible
        ) {
            Button("Sign Out", role: .destructive) { authService.signOut() }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("You will be returned to the sign-in screen.")
        }
    }

    private func sectionHeader(_ text: String) -> some View {
        Text(text)
            .font(.caption)
            .foregroundStyle(Color.appTextSecondary)
            .textCase(.uppercase)
            .tracking(0.5)
    }
}

// MARK: – Sub-views

private struct InfoRow: View {
    let label: String
    let value: String

    var body: some View {
        HStack {
            Text(label)
                .font(.subheadline)
                .foregroundStyle(Color.appTextSecondary)
            Spacer()
            Text(value)
                .font(.subheadline)
                .foregroundStyle(Color.white)
        }
    }
}

private struct MiniGradeBadge: View {
    let grade: String

    var body: some View {
        Text(grade)
            .font(.caption2.bold())
            .foregroundStyle(.white)
            .frame(width: 22, height: 22)
            .background(grade.gradeColor)
            .clipShape(RoundedRectangle(cornerRadius: 5))
    }
}

private struct PrivacySheet: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text(privacyText)
                        .font(.body)
                        .foregroundStyle(Color.appTextSecondary)
                        .padding()
                }
            }
            .background(Color.appBackground.ignoresSafeArea())
            .navigationTitle("Privacy Policy")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") { dismiss() }
                        .foregroundStyle(Color.appAccent)
                }
            }
        }
        .preferredColorScheme(.dark)
    }

    private var privacyText: String {
        """
        FitSphere Privacy Policy

        FitSphere does not collect, sell, or share your personal data with third parties.

        Health Data: FitSphere reads activity data (steps, active energy) from Apple Health solely to display your daily progress within the app. This data is never transmitted to external servers.

        Camera: Your camera is used exclusively for real-time form analysis. No video is recorded or stored.

        AI Requests: Workout recommendations are generated via the Groq API. Only anonymized fitness parameters (age, goal, fitness level) are sent — never your name or health records.

        Data Storage: Profile information is stored locally on your device and synced to Firebase Firestore when you are signed in.

        Contact: riskijambi52@gmail.com
        """
    }
}

// MARK: – Edit Profile Sheet

private struct EditProfileSheet: View {
    @EnvironmentObject var profile: UserProfile
    @Environment(\.dismiss) private var dismiss

    private let genderOptions   = ["male", "female", "other"]
    private let activityOptions = ["sedentary", "lightly_active", "moderately_active", "very_active"]
    private let timeOptions     = ["morning", "afternoon", "evening"]

    private func activityLabel(_ a: String) -> String {
        switch a {
        case "sedentary":         return "Sedentary"
        case "lightly_active":    return "Lightly Active"
        case "moderately_active": return "Moderately Active"
        case "very_active":       return "Very Active"
        default:                  return a
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {

                    fieldSection("Name") {
                        TextField("Your name", text: $profile.name)
                            .editField()
                    }

                    fieldSection("Gender") {
                        Picker("Gender", selection: $profile.gender) {
                            ForEach(genderOptions, id: \.self) {
                                Text($0.capitalized).tag($0)
                            }
                        }
                        .pickerStyle(.segmented)
                    }

                    fieldSection("Age") {
                        Stepper("\(profile.age) years old",
                                value: $profile.age, in: 18...80, step: 1)
                            .foregroundStyle(Color.white)
                            .editField()
                    }

                    fieldSection("Weight — \(String(format: "%.1f", profile.weightKg)) kg") {
                        Slider(value: $profile.weightKg, in: 30...200, step: 0.5)
                            .tint(Color.appAccent)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 14)
                            .background(Color.appSurface)
                            .clipShape(RoundedRectangle(cornerRadius: 10))
                    }

                    fieldSection("Target Weight — \(profile.targetWeightKg > 0 ? String(format: "%.1f kg", profile.targetWeightKg) : "Not set")") {
                        Slider(value: $profile.targetWeightKg, in: 0...200, step: 0.5)
                            .tint(Color(hex: "#F59E0B"))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 14)
                            .background(Color.appSurface)
                            .clipShape(RoundedRectangle(cornerRadius: 10))
                    }

                    fieldSection("Height") {
                        Stepper("\(Int(profile.heightCm)) cm",
                                value: $profile.heightCm, in: 100...220, step: 1)
                            .foregroundStyle(Color.white)
                            .editField()
                    }

                    fieldSection("Activity Level") {
                        Picker("Activity Level", selection: $profile.activityLevel) {
                            ForEach(activityOptions, id: \.self) {
                                Text(activityLabel($0)).tag($0)
                            }
                        }
                        .pickerStyle(.menu)
                        .tint(.appAccent)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .editField()
                    }

                    fieldSection("Workouts per Week") {
                        Stepper("\(profile.workoutsPerWeek) days/week",
                                value: $profile.workoutsPerWeek, in: 1...7)
                            .foregroundStyle(Color.white)
                            .editField()
                    }

                    fieldSection("Preferred Workout Time") {
                        Picker("Time", selection: $profile.preferredWorkoutTime) {
                            ForEach(timeOptions, id: \.self) {
                                Text($0.capitalized).tag($0)
                            }
                        }
                        .pickerStyle(.segmented)
                    }
                }
                .padding(20)
            }
            .background(Color.appBackground.ignoresSafeArea())
            .navigationTitle("Edit Profile")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") { dismiss() }
                        .foregroundStyle(Color.appAccent)
                }
            }
        }
    }

    private func fieldSection<Content: View>(
        _ label: String,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(label)
                .font(.caption)
                .foregroundStyle(Color.appTextSecondary)
                .textCase(.uppercase)
                .tracking(0.5)
            content()
        }
    }
}

private extension View {
    func editField() -> some View {
        self
            .font(.body)
            .padding(12)
            .background(Color.appSurface)
            .clipShape(RoundedRectangle(cornerRadius: 10))
    }
}
