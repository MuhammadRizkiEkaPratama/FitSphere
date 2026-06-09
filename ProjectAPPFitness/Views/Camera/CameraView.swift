import SwiftUI
import AVFoundation

struct CameraView: View {
    @StateObject private var cameraService  = CameraService()
    @StateObject private var poseService    = PoseDetectionService()
    @StateObject private var viewModel      = CameraViewModel()
    @EnvironmentObject var sessionStore:  SessionStore
    @EnvironmentObject var scheduleStore: WorkoutScheduleStore
    @State private var selectedExercise      = "squat"
    @State private var dotPulse              = false
    @State private var currentSet:           Int    = 1
    @State private var targetSets:           Int    = 3
    @State private var isRestingBetweenSets: Bool   = false
    @State private var restCountdown:        Int    = 0
    @State private var setRestTimer:         Timer? = nil
    @State private var isLandscape:          Bool   = false
    @State private var showControlPanel:     Bool   = true
    @State private var visibleCoachingMessage: String = ""
    @State private var showCoachingBanner:     Bool   = false
    @State private var coachingBannerTask:     Task<Void, Never>? = nil

    var body: some View {
        GeometryReader { geo in
            ZStack {
                if !hasScheduleToday {
                    noScheduleView
                } else if cameraService.permissionGranted {
                    cameraContent
                } else {
                    permissionView
                }
            }
            .onAppear {
                isLandscape = geo.size.width > geo.size.height
            }
            .onChange(of: geo.size) { newSize in
                withAnimation(.easeInOut(duration: 0.3)) {
                    isLandscape = newSize.width > newSize.height
                }
            }
        }
        .task {
            sessionStore.load()
            cameraService.onFrameCaptured = { buffer, shouldRunML in
                poseService.detect(sampleBuffer: buffer)
                if shouldRunML {
                    Task {
                        await viewModel.classifier.classifyWithML(sampleBuffer: buffer)
                        await MainActor.run {
                            viewModel.recordFormScore(viewModel.classifier.confidence)
                        }
                    }
                }
            }
            await cameraService.checkPermission()
            cameraService.start()
        }
        .onAppear {
            viewModel.onSessionCompleted = { session in
                scheduleStore.syncSession(session)
            }
            let exercises = availableExercises
            if exercises.isEmpty {
                selectedExercise = "squat"
            } else if !exercises.contains(selectedExercise), let first = exercises.first {
                selectedExercise = first
            }
        }
        .onDisappear {
            cameraService.stop()
            viewModel.invalidateTimer()
            setRestTimer?.invalidate()
            setRestTimer = nil
        }
        .onChange(of: viewModel.sessionActive) { active in
            if active {
                DispatchQueue.main.asyncAfter(deadline: .now() + 3) {
                    withAnimation(.easeInOut(duration: 0.4)) {
                        showControlPanel = false
                    }
                }
            } else {
                withAnimation(.easeInOut(duration: 0.4)) {
                    showControlPanel = true
                }
                coachingBannerTask?.cancel()
                withAnimation(.easeOut(duration: 0.3)) {
                    showCoachingBanner = false
                }
            }
        }
        .onChange(of: poseService.coachingTrigger) { _ in
            guard !poseService.coachingMessage.isEmpty else { return }
            displayCoachingBanner(message: poseService.coachingMessage)
        }
        .sheet(isPresented: $viewModel.showSessionSummary) {
            if let session = viewModel.currentSession {
                SessionSummaryView(
                    session:              session,
                    classificationSource: viewModel.classifier.classificationSource,
                    onDismiss: {
                        viewModel.showSessionSummary = false
                        poseService.resetReps()
                    },
                    store: sessionStore
                )
            }
        }
    }

    // MARK: – Camera layers

    private var cameraContent: some View {
        ZStack(alignment: .top) {
            CameraPreviewView(session: cameraService.session)
                .ignoresSafeArea()

            GeometryReader { geo in
                PoseOverlayView(
                    joints:        poseService.detectedJoints,
                    size:          geo.size,
                    feedbackColor: poseService.feedbackColor,
                    anglePoints:   poseService.anglePoints,
                    angleValue:    poseService.angleValue
                )
            }
            .ignoresSafeArea()

            // Top badges row
            HStack(alignment: .top) {
                if viewModel.sessionActive { sessionBadge }
                Spacer()
                if viewModel.classifier.confidence > 0.7 { classifierBadge }
                if viewModel.sessionActive { detectionQualityBadge }
            }
            .padding(.horizontal, 16)
            .padding(.top, 56)

            // Camera hint
            VStack {
                Spacer().frame(height: 100)
                cameraHintBanner
                Spacer()
            }

            // Form accuracy ring (only during active session)
            if viewModel.sessionActive {
                VStack {
                    HStack {
                        Spacer()
                        formAccuracyOverlay
                            .padding(.top, 108)
                            .padding(.trailing, 16)
                    }
                    Spacer()
                }
            }

            // Coaching banner overlay
            coachingBannerOverlay

            // "Tap to show controls" hint
            if viewModel.sessionActive && !showControlPanel {
                VStack {
                    Spacer()
                    Text("Tap to show controls")
                        .font(.caption2)
                        .foregroundStyle(Color.white.opacity(0.5))
                        .padding(.bottom, 12)
                }
            }
        }
        .onTapGesture {
            guard viewModel.sessionActive else { return }
            withAnimation(.easeInOut(duration: 0.3)) {
                showControlPanel.toggle()
            }
            if showControlPanel {
                DispatchQueue.main.asyncAfter(deadline: .now() + 3) {
                    withAnimation(.easeInOut(duration: 0.4)) {
                        showControlPanel = false
                    }
                }
            }
        }
        .if(isLandscape) { view in
            view.safeAreaInset(edge: .trailing, spacing: 0) {
                landscapeControlPanel
            }
        }
        .if(!isLandscape) { view in
            view.safeAreaInset(edge: .bottom, spacing: 0) {
                if showControlPanel || !viewModel.sessionActive {
                    controlPanel
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
        }
    }

    // MARK: – Form accuracy overlay

    private var formAccuracyOverlay: some View {
        VStack(spacing: 4) {
            ZStack {
                Circle()
                    .stroke(Color.white.opacity(0.2), lineWidth: 4)
                    .frame(width: 56, height: 56)
                Circle()
                    .trim(from: 0, to: poseService.formAccuracy)
                    .stroke(
                        poseService.formAccuracy > 0.7 ? Color.appAccent :
                        poseService.formAccuracy > 0.4 ? Color(hex: "#F59E0B") :
                        Color(hex: "#EF4444"),
                        style: StrokeStyle(lineWidth: 4, lineCap: .round)
                    )
                    .frame(width: 56, height: 56)
                    .rotationEffect(.degrees(-90))
                    .animation(.easeInOut(duration: 0.3), value: poseService.formAccuracy)
                Text("\(Int(poseService.formAccuracy * 100))%")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(Color.white)
            }
            Text("Form")
                .font(.caption2.bold())
                .foregroundStyle(Color.white.opacity(0.8))
        }
        .padding(8)
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    // MARK: – Camera hint

    private func cameraHint(for exercise: String) -> (icon: String, text: String) {
        switch exercise {
        case "squat":  return ("arrow.left.and.right", "Point camera from the SIDE")
        case "pushup": return ("arrow.left.and.right", "Point camera from the SIDE")
        case "lunge":  return ("arrow.left.and.right", "Point camera from the SIDE")
        case "plank":  return ("arrow.left.and.right", "Point camera from the SIDE")
        default:       return ("video.fill",            "Position yourself in frame")
        }
    }

    private var cameraHintBanner: some View {
        let hint = cameraHint(for: selectedExercise)
        return HStack(spacing: 6) {
            Image(systemName: hint.icon)
                .font(.caption2.bold())
            Text(hint.text)
                .font(.caption2.bold())
        }
        .foregroundStyle(Color.white)
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(Color.black.opacity(0.55))
        .clipShape(Capsule())
        .padding(.top, 8)
    }

    // MARK: – Bottom control panel (portrait)

    private var controlPanel: some View {
        VStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 8) {
                HStack(alignment: .center, spacing: 12) {
                    VStack(alignment: .leading, spacing: 0) {
                        Text("\(poseService.repCount)")
                            .font(.system(size: 42, weight: .bold, design: .rounded))
                            .foregroundStyle(Color.appAccent)
                            .contentTransition(.numericText())
                            .animation(.spring(response: 0.3, dampingFraction: 0.7),
                                       value: poseService.repCount)
                        Text("reps")
                            .font(.caption2)
                            .foregroundStyle(Color.white.opacity(0.6))
                    }
                    Spacer()
                    if let primary = poseService.primaryFeedback {
                        HStack(spacing: 6) {
                            Image(systemName: primary.icon)
                                .font(.caption.bold())
                            Text(primary.message)
                                .font(.caption.bold())
                                .lineLimit(2)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .foregroundStyle(primary.color)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(primary.color.opacity(0.15))
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                        .frame(maxWidth: 200, alignment: .trailing)
                        .animation(.easeInOut(duration: 0.2), value: primary.message)
                    }
                }

                let secondaryFeedbacks = Array(
                    poseService.formFeedbacks.dropFirst()
                        .filter { $0.severity == .warning || $0.severity == .error }
                        .prefix(2)
                )
                if !secondaryFeedbacks.isEmpty {
                    VStack(alignment: .leading, spacing: 4) {
                        ForEach(secondaryFeedbacks.indices, id: \.self) { i in
                            let fb = secondaryFeedbacks[i]
                            HStack(spacing: 6) {
                                Image(systemName: fb.icon)
                                    .font(.caption2)
                                Text(fb.message)
                                    .font(.caption2)
                                    .lineLimit(1)
                            }
                            .foregroundStyle(fb.color)
                        }
                    }
                    .padding(.horizontal, 6)
                    .padding(.vertical, 4)
                    .background(Color.black.opacity(0.3))
                    .clipShape(RoundedRectangle(cornerRadius: 6))
                    .transition(.opacity.combined(with: .move(edge: .top)))
                    .animation(.easeInOut(duration: 0.3), value: secondaryFeedbacks.count)
                }

                if poseService.angleValue > 0 {
                    angleProgressBar
                }
            }

            HStack(spacing: 8) {
                Text("SET")
                    .font(.caption2.bold())
                    .foregroundStyle(Color.appTextSecondary)
                HStack(spacing: 4) {
                    ForEach(1...targetSets, id: \.self) { i in
                        RoundedRectangle(cornerRadius: 3)
                            .fill(i < currentSet  ? Color.appAccent :
                                  i == currentSet ? Color.appAccent.opacity(0.5) :
                                  Color.appSurfaceUp)
                            .frame(width: 24, height: 6)
                    }
                }
                Spacer()
                if isRestingBetweenSets {
                    Text("Rest \(restCountdown)s")
                        .font(.caption.bold())
                        .foregroundStyle(Color.appWarning)
                } else {
                    Button("Next Set") { advanceSet() }
                        .font(.caption.bold())
                        .foregroundStyle(currentSet < targetSets ? Color.appAccent : Color.appTextMuted)
                        .disabled(currentSet >= targetSets)
                }
            }

            if hasScheduleToday {
                HStack {
                    Image(systemName: "calendar.badge.checkmark")
                        .font(.caption2)
                        .foregroundStyle(Color.appAccent)
                    Text("From today's schedule")
                        .font(.caption2)
                        .foregroundStyle(Color.appTextSecondary)
                    Spacer()
                    Text("\(todayPoseExercises.count) trackable")
                        .font(.caption2)
                        .foregroundStyle(Color.appTextSecondary)
                }
            }

            Picker("Exercise", selection: $selectedExercise) {
                if availableExercises.isEmpty {
                    Text("No exercises available").tag("none")
                } else {
                    ForEach(availableExercises, id: \.self) { exercise in
                        Text(displayName(for: exercise)).tag(exercise)
                    }
                }
            }
            .pickerStyle(.segmented)
            .onChange(of: selectedExercise) { _ in
                poseService.currentExercise = selectedExercise
                poseService.resetReps()
            }

            if !viewModel.sessionActive {
                HStack(spacing: 10) {
                    Button("Start Session") {
                        currentSet = 1
                        isRestingBetweenSets = false
                        setRestTimer?.invalidate()
                        setRestTimer = nil
                        viewModel.startSession(exercise: selectedExercise)
                    }
                    .font(.subheadline.bold())
                    .foregroundStyle(Color.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 13)
                    .background(Color.appAccent)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .accessibilityLabel("Start exercise session")

                    Button {
                        poseService.resetReps()
                    } label: {
                        Image(systemName: "arrow.counterclockwise")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(Color.white)
                            .frame(width: 46, height: 46)
                            .background(Color.appSurfaceUp.opacity(0.8))
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                    .accessibilityLabel("Reset rep counter")
                }
            } else {
                Button {
                    viewModel.endSession(
                        exercise: selectedExercise,
                        repCount: poseService.repCount
                    )
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "stop.fill")
                        Text("End Session")
                    }
                    .font(.subheadline.bold())
                    .foregroundStyle(Color.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 13)
                    .background(Color.appDanger)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                }
                .accessibilityLabel("End session and view summary")
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 14)
        .padding(.bottom, 18)
        .background(.ultraThinMaterial)
    }

    // MARK: – Detection quality badge

    private var detectionQualityBadge: some View {
        let jointCount = poseService.detectedJoints.count
        let quality: String    = jointCount >= 10 ? "●●●" : jointCount >= 6 ? "●●○" : "●○○"
        let qualityColor: Color = jointCount >= 10 ? .appAccent
                                : jointCount >= 6  ? Color(hex: "#F59E0B")
                                : Color(hex: "#EF4444")
        return HStack(spacing: 4) {
            Text(quality)
                .font(.system(size: 10, weight: .bold, design: .monospaced))
                .foregroundStyle(qualityColor)
            Text("\(jointCount) pts")
                .font(.caption2)
                .foregroundStyle(Color.white.opacity(0.7))
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 5)
        .background(.ultraThinMaterial)
        .clipShape(Capsule())
    }

    // MARK: – Coaching banner

    private var coachingBannerOverlay: some View {
        let isPositive = visibleCoachingMessage.contains("🔥")
            || visibleCoachingMessage.contains("💪")
            || visibleCoachingMessage.contains("Perfect")
            || visibleCoachingMessage.contains("Excellent")
            || visibleCoachingMessage.contains("Great")
        let bannerColor: Color = isPositive ? .appAccent : Color(hex: "#F59E0B")
        let iconName = isPositive ? "checkmark.circle.fill" : "exclamationmark.triangle.fill"
        let cleanText = visibleCoachingMessage
            .replacingOccurrences(of: "🔥", with: "")
            .replacingOccurrences(of: "💪", with: "")
            .trimmingCharacters(in: .whitespaces)

        return VStack {
            Spacer()
            if showCoachingBanner {
                HStack(spacing: 12) {
                    Image(systemName: iconName)
                        .font(.title2)
                        .foregroundStyle(bannerColor)
                    Text(cleanText)
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(Color.white)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(.horizontal, 18)
                .padding(.vertical, 14)
                .background(
                    RoundedRectangle(cornerRadius: 16)
                        .fill(.ultraThinMaterial)
                        .overlay(
                            RoundedRectangle(cornerRadius: 16)
                                .stroke(bannerColor.opacity(0.5), lineWidth: 1.5)
                        )
                )
                .padding(.horizontal, 24)
                .padding(.bottom, isLandscape ? 20 : 180)
                .transition(
                    .asymmetric(
                        insertion: .move(edge: .bottom).combined(with: .opacity),
                        removal:   .opacity
                    )
                )
            }
        }
        .allowsHitTesting(false)
    }

    private func displayCoachingBanner(message: String) {
        coachingBannerTask?.cancel()
        visibleCoachingMessage = message
        withAnimation(.spring(response: 0.3, dampingFraction: 0.75)) {
            showCoachingBanner = true
        }
        coachingBannerTask = Task {
            try? await Task.sleep(nanoseconds: 2_500_000_000)
            guard !Task.isCancelled else { return }
            await MainActor.run {
                withAnimation(.easeOut(duration: 0.4)) {
                    showCoachingBanner = false
                }
            }
        }
    }

    // MARK: – Angle progress bar

    private var angleProgressBar: some View {
        let angle    = poseService.angleValue
        let primary  = poseService.primaryFeedback
        let targetMin = primary?.targetMin ?? 80.0
        let targetMax = primary?.targetMax ?? 110.0
        let progress  = max(0.0, min(1.0, (180 - angle) / 180))

        return VStack(alignment: .leading, spacing: 3) {
            HStack {
                Text("Angle")
                    .font(.caption2)
                    .foregroundStyle(Color.appTextSecondary)
                Spacer()
                Text("\(Int(angle))° / target \(Int(targetMin))°–\(Int(targetMax))°")
                    .font(.caption2.monospacedDigit())
                    .foregroundStyle(Color.appTextSecondary)
            }
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 4)
                        .fill(Color.appSurfaceUp)
                        .frame(height: 6)
                    let rangeStart = (1 - targetMax / 180) * geo.size.width
                    let rangeWidth = (targetMax - targetMin) / 180 * geo.size.width
                    RoundedRectangle(cornerRadius: 4)
                        .fill(Color.appAccent.opacity(0.3))
                        .frame(width: max(0, rangeWidth), height: 6)
                        .offset(x: max(0, rangeStart))
                    RoundedRectangle(cornerRadius: 4)
                        .fill(poseService.feedbackColor)
                        .frame(width: max(4, progress * geo.size.width), height: 6)
                        .animation(.easeInOut(duration: 0.15), value: angle)
                }
            }
            .frame(height: 6)
        }
    }

    // MARK: – Trailing control panel (landscape)

    private var landscapeControlPanel: some View {
        VStack(spacing: 10) {
            VStack(spacing: 0) {
                Text("\(poseService.repCount)")
                    .font(.system(size: 32, weight: .bold, design: .rounded))
                    .foregroundStyle(Color.appAccent)
                    .contentTransition(.numericText())
                Text("reps")
                    .font(.caption2)
                    .foregroundStyle(Color.white.opacity(0.6))
            }

            Text(poseService.feedbackText)
                .font(.caption.bold())
                .foregroundStyle(poseService.feedbackColor)
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)

            Divider().background(Color.white.opacity(0.2))

            VStack(spacing: 6) {
                ForEach(availableExercises, id: \.self) { exercise in
                    Button {
                        selectedExercise = exercise
                        poseService.currentExercise = exercise
                        poseService.resetReps()
                    } label: {
                        Text(displayName(for: exercise))
                            .font(.caption.bold())
                            .foregroundStyle(
                                selectedExercise == exercise ? Color.black : Color.appTextSecondary
                            )
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 6)
                            .background(
                                selectedExercise == exercise ? Color.appAccent : Color.appSurface
                            )
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                    }
                    .buttonStyle(.plain)
                }
            }

            Divider().background(Color.white.opacity(0.2))

            if !viewModel.sessionActive {
                Button("Start") {
                    currentSet = 1
                    isRestingBetweenSets = false
                    setRestTimer?.invalidate()
                    setRestTimer = nil
                    viewModel.startSession(exercise: selectedExercise)
                }
                .font(.caption.bold())
                .foregroundStyle(Color.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
                .background(Color.appAccent)
                .clipShape(RoundedRectangle(cornerRadius: 10))
            } else {
                Button("End") {
                    viewModel.endSession(
                        exercise: selectedExercise,
                        repCount: poseService.repCount
                    )
                }
                .font(.caption.bold())
                .foregroundStyle(Color.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
                .background(Color.appDanger)
                .clipShape(RoundedRectangle(cornerRadius: 10))
            }
        }
        .padding(12)
        .frame(width: 110)
        .background(.ultraThinMaterial)
    }

    // MARK: – Overlay badges

    private var sessionBadge: some View {
        HStack(spacing: 6) {
            Circle()
                .fill(Color.appDanger)
                .frame(width: 7, height: 7)
                .opacity(dotPulse ? 1 : 0.25)
                .onAppear {
                    withAnimation(.easeInOut(duration: 0.7).repeatForever(autoreverses: true)) {
                        dotPulse = true
                    }
                }
                .onDisappear { dotPulse = false }
            Text(displayName(for: selectedExercise))
                .font(.caption.bold())
                .foregroundStyle(Color.white)
            Text(viewModel.elapsedFormatted)
                .font(.caption.monospacedDigit())
                .foregroundStyle(Color.white.opacity(0.85))
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(.ultraThinMaterial)
        .clipShape(Capsule())
    }

    private var classifierBadge: some View {
        Text("\(viewModel.classifier.classifiedExercise.capitalized) \(Int(viewModel.classifier.confidence * 100))%")
            .font(.caption2.bold())
            .foregroundStyle(Color.white)
            .padding(.horizontal, 8)
            .padding(.vertical, 5)
            .background(.ultraThinMaterial)
            .clipShape(Capsule())
    }

    // MARK: – Helpers

    private var todayPoseExercises: [String] {
        let fromSchedule: [String] = scheduleStore.todayExerciseNames.compactMap { name in
            let lower = name.lowercased()
            if lower.contains("squat") { return "squat" }
            if lower.contains("push")  { return "pushup" }
            if lower.contains("lunge") { return "lunge" }
            if lower.contains("plank") { return "plank" }
            return nil
        }
        var seen = Set<String>()
        return fromSchedule.filter { seen.insert($0).inserted }
    }

    private var hasScheduleToday: Bool { scheduleStore.hasTodaySchedule }
    private var availableExercises: [String] { todayPoseExercises }

    private func displayName(for exercise: String) -> String {
        switch exercise {
        case "pushup": return "Push-up"
        case "squat":  return "Squat"
        case "lunge":  return "Lunge"
        case "plank":  return "Plank"
        default:       return exercise.capitalized
        }
    }

    private func advanceSet() {
        guard currentSet < targetSets else { return }
        restCountdown = 60
        isRestingBetweenSets = true
        setRestTimer?.invalidate()
        setRestTimer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { timer in
            DispatchQueue.main.async {
                if self.restCountdown > 0 {
                    self.restCountdown -= 1
                } else {
                    timer.invalidate()
                    self.setRestTimer = nil
                    self.isRestingBetweenSets = false
                    self.currentSet += 1
                    self.poseService.resetReps()
                }
            }
        }
    }

    // MARK: – No schedule empty state

    private var noScheduleView: some View {
        ZStack {
            Color.appBackground.ignoresSafeArea()
            VStack(spacing: 24) {
                Spacer()
                ZStack {
                    Circle()
                        .fill(Color.appSurface)
                        .frame(width: 100, height: 100)
                    Image(systemName: "calendar.badge.exclamationmark")
                        .font(.system(size: 44))
                        .foregroundStyle(Color.appAccent)
                }
                VStack(spacing: 8) {
                    Text("No Workout Scheduled")
                        .font(.title3.bold())
                        .foregroundStyle(Color.white)
                    Text("Add a workout to today's schedule\nto use Form Check")
                        .font(.subheadline)
                        .foregroundStyle(Color.appTextSecondary)
                        .multilineTextAlignment(.center)
                }
                VStack(spacing: 12) {
                    Button {
                        NotificationCenter.default.post(
                            name: NSNotification.Name("SwitchToTab"),
                            object: nil,
                            userInfo: ["tab": 4]
                        )
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: "calendar.badge.plus")
                            Text("Schedule Today's Workout").font(.subheadline.bold())
                        }
                        .foregroundStyle(Color.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(Color.appAccent)
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                    }
                    .buttonStyle(.plain)

                    Button {
                        NotificationCenter.default.post(
                            name: NSNotification.Name("SwitchToTab"),
                            object: nil,
                            userInfo: ["tab": 1]
                        )
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: "sparkles")
                            Text("View AI Workout Plan").font(.subheadline)
                        }
                        .foregroundStyle(Color.appTextSecondary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 32)
                Spacer()
            }
            .padding()
        }
    }

    // MARK: – Permission denied

    private var permissionView: some View {
        ZStack {
            Color.appBackground.ignoresSafeArea()
            VStack(spacing: 20) {
                Image(systemName: "camera.slash")
                    .font(.system(size: 60))
                    .foregroundStyle(Color.appAccent)
                Text("Camera Access Required")
                    .font(.title2.bold())
                    .foregroundStyle(Color.white)
                Text("Please enable camera in Settings")
                    .font(.subheadline)
                    .foregroundStyle(Color.appTextSecondary)
                    .multilineTextAlignment(.center)
                Button("Open Settings") {
                    if let url = URL(string: UIApplication.openSettingsURLString) {
                        UIApplication.shared.open(url)
                    }
                }
                .font(.headline)
                .foregroundStyle(Color.white)
                .padding(.horizontal, 24)
                .padding(.vertical, 12)
                .background(Color.appAccent)
                .clipShape(RoundedRectangle(cornerRadius: 10))
            }
            .padding()
        }
    }
}
