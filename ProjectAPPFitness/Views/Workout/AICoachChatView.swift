import SwiftUI

struct AICoachChatView: View {
    @EnvironmentObject var userProfile: UserProfile
    @ObservedObject var viewModel: WorkoutViewModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 0) {

            // Header
            HStack {
                Text("AI Coach")
                    .font(.headline)
                    .foregroundStyle(Color.white)
                Spacer()
                if !viewModel.chatMessages.isEmpty {
                    Button {
                        viewModel.chatMessages.removeAll()
                    } label: {
                        Image(systemName: "trash")
                            .font(.subheadline)
                            .foregroundStyle(Color.appTextSecondary)
                    }
                    .accessibilityLabel("Clear chat")
                }
                Button { dismiss() } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.title2)
                        .foregroundStyle(Color.appTextSecondary)
                }
                .accessibilityLabel("Dismiss")
                .padding(.leading, 8)
            }
            .padding()
            .background(Color.appSurface)

            // Message list
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 10) {
                        ForEach(viewModel.chatMessages) { msg in
                            ChatBubble(message: msg)
                                .id(msg.id)
                        }
                        if viewModel.isChatLoading {
                            TypingIndicator()
                                .id("typing")
                        }
                    }
                    .padding()
                }
                .background(Color.appBackground)
                .onChange(of: viewModel.chatMessages.count) { _ in
                    scroll(proxy: proxy)
                }
                .onChange(of: viewModel.isChatLoading) { _ in
                    scroll(proxy: proxy)
                }
            }

            // Quick action chips
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    QuickChip(label: "New workout 🔄") {
                        viewModel.userInput = "Give me a new workout plan"
                        Task { await viewModel.sendChatMessage(profile: userProfile) }
                    }
                    QuickChip(label: "Change goal 🎯") {
                        viewModel.userInput = "I want to change my fitness goal"
                        Task { await viewModel.sendChatMessage(profile: userProfile) }
                    }
                    QuickChip(label: "Motivation 💪") {
                        viewModel.userInput = "Give me some motivation"
                        Task { await viewModel.sendChatMessage(profile: userProfile) }
                    }
                    QuickChip(label: "Rest advice 😴") {
                        viewModel.userInput = "Should I rest today?"
                        Task { await viewModel.sendChatMessage(profile: userProfile) }
                    }
                    QuickChip(label: "Tip for today 📋") {
                        viewModel.userInput = "Give me a fitness tip for today"
                        Task { await viewModel.sendChatMessage(profile: userProfile) }
                    }
                }
                .padding(.horizontal)
                .padding(.vertical, 6)
            }
            .background(Color.appSurface)

            // Input bar
            HStack(spacing: 10) {
                TextField("Ask about your workout…", text: $viewModel.userInput)
                    .padding(10)
                    .background(Color.appSurface)
                    .clipShape(RoundedRectangle(cornerRadius: 20))
                    .foregroundStyle(Color.white)

                Button {
                    Task { await viewModel.sendChatMessage(profile: userProfile) }
                } label: {
                    Image(systemName: "paperplane.fill")
                        .font(.title3)
                        .foregroundStyle(sendButtonColor)
                }
                .disabled(viewModel.userInput.trimmingCharacters(in: .whitespaces).isEmpty
                          || viewModel.isChatLoading)
                .accessibilityLabel("Send message")
            }
            .padding(.horizontal)
            .padding(.vertical, 10)
            .background(Color.appSurface)
        }
        .background(Color.appBackground.ignoresSafeArea())
        .preferredColorScheme(.dark)
        .onAppear {
            if viewModel.chatMessages.isEmpty {
                let greeting = "Hi \(userProfile.name.isEmpty ? "there" : userProfile.name)! I'm your FitSphere AI coach. Ask me anything about your workout! 💪"
                viewModel.chatMessages.append(
                    WorkoutViewModel.ChatMessage(role: "assistant", content: greeting, timestamp: Date.now)
                )
            }

            viewModel.onProfileUpdate = { field, value in
                switch field {
                case "fitnessGoal":
                    userProfile.fitnessGoal = value
                case "fitnessLevel":
                    userProfile.fitnessLevel = value
                case "dailyCalorieGoal":
                    userProfile.dailyCalorieGoal = Int(value) ?? userProfile.dailyCalorieGoal
                case "weightKg":
                    userProfile.weightKg = Double(value) ?? userProfile.weightKg
                case "heightCm":
                    userProfile.heightCm = Double(value) ?? userProfile.heightCm
                case "age":
                    userProfile.age = Int(value) ?? userProfile.age
                case "name":
                    userProfile.name = value
                default:
                    break
                }
            }
            viewModel.onRegeneratePlan = {
                Task { await viewModel.fetchWorkout(profile: userProfile) }
            }
            viewModel.onAddNote = { exerciseName, note in
                guard var plan = viewModel.workoutPlan else { return }
                if let i = plan.exercises.firstIndex(where: {
                    $0.name.lowercased() == exerciseName.lowercased()
                }) {
                    plan.exercises[i].notes = note
                    viewModel.workoutPlan = plan
                }
            }
        }
    }

    private var sendButtonColor: Color {
        viewModel.userInput.trimmingCharacters(in: .whitespaces).isEmpty ? .appTextMuted : .appAccent
    }

    private func scroll(proxy: ScrollViewProxy) {
        withAnimation {
            if viewModel.isChatLoading {
                proxy.scrollTo("typing", anchor: .bottom)
            } else if let last = viewModel.chatMessages.last {
                proxy.scrollTo(last.id, anchor: .bottom)
            }
        }
    }
}

// MARK: – Chat bubble

private struct ChatBubble: View {
    let message: WorkoutViewModel.ChatMessage
    private var isUser: Bool { message.role == "user" }

    var body: some View {
        if message.role == "system" {
            Text(message.content)
                .font(.caption)
                .foregroundStyle(Color.appAccent)
                .frame(maxWidth: .infinity, alignment: .center)
                .padding(.vertical, 4)
        } else {
            HStack(alignment: .bottom, spacing: 0) {
                if isUser { Spacer(minLength: 48) }
                Text(message.content)
                    .font(.subheadline)
                    .foregroundStyle(Color.white)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .background(isUser ? Color.appAccent : Color.appSurface)
                    .clipShape(RoundedRectangle(cornerRadius: 18))
                if !isUser { Spacer(minLength: 48) }
            }
        }
    }
}

// MARK: – Quick chip

private struct QuickChip: View {
    let label:  String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(label)
                .font(.caption.bold())
                .foregroundStyle(Color.white)
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .background(Color.appSurfaceUp)
                .clipShape(Capsule())
        }
        .buttonStyle(.plain)
    }
}

// MARK: – Typing indicator

private struct TypingIndicator: View {
    @State private var phase = false

    var body: some View {
        HStack(spacing: 5) {
            ForEach(0..<3, id: \.self) { i in
                Circle()
                    .frame(width: 8, height: 8)
                    .foregroundStyle(Color.appTextSecondary)
                    .opacity(phase ? 1 : 0.3)
                    .animation(
                        .easeInOut(duration: 0.5)
                            .repeatForever(autoreverses: true)
                            .delay(Double(i) * 0.15),
                        value: phase
                    )
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .background(Color.appSurface)
        .clipShape(RoundedRectangle(cornerRadius: 18))
        .onAppear { phase = true }
    }
}
