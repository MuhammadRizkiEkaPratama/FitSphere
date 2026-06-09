import Vision
import AVFoundation
import SwiftUI

// MARK: – Form feedback types

enum FeedbackSeverity {
    case good
    case warning
    case error
    case info
}

struct FormFeedback {
    let message:   String
    let severity:  FeedbackSeverity
    let angle:     Double
    let targetMin: Double
    let targetMax: Double

    var color: Color {
        switch severity {
        case .good:    return Color.appAccent
        case .warning: return Color(hex: "#F59E0B")
        case .error:   return Color(hex: "#EF4444")
        case .info:    return Color.appTextSecondary
        }
    }

    var icon: String {
        switch severity {
        case .good:    return "checkmark.circle.fill"
        case .warning: return "exclamationmark.triangle.fill"
        case .error:   return "xmark.circle.fill"
        case .info:    return "info.circle"
        }
    }
}

// MARK: – Service

class PoseDetectionService: ObservableObject {

    @Published var detectedJoints: [VNHumanBodyPoseObservation.JointName: CGPoint] = [:]
    @Published var feedbackText    = "Get in position"
    @Published var feedbackColor   = Color.appTextSecondary
    @Published var repCount        = 0
    @Published var currentExercise = "squat"
    @Published var anglePoints: [CGPoint] = []
    @Published var angleValue:  Double    = 0
    @Published var formAccuracy: Double   = 0.0
    @Published var formFeedbacks: [FormFeedback] = []
    @Published var primaryFeedback: FormFeedback? = nil
    @Published var coachingMessage: String = ""
    @Published var coachingTrigger: Int    = 0

    private let request = VNDetectHumanBodyPoseRequest()
    private var isDown  = false

    // MARK: – Adaptive confidence threshold

    private var adaptiveConfidenceThreshold: Double = 0.6
    private var consecutiveLowFrames: Int = 0

    // MARK: – Joint persistence

    private var lastKnownJoints: [VNHumanBodyPoseObservation.JointName: CGPoint] = [:]
    private var jointAgeCounts:  [VNHumanBodyPoseObservation.JointName: Int]     = [:]
    private let maxJointAge = 4

    // MARK: – Joint smoothing (EMA)

    private var smoothedJoints: [VNHumanBodyPoseObservation.JointName: CGPoint] = [:]
    private let smoothingFactor: Double = 0.4

    private func smooth(
        joints: [VNHumanBodyPoseObservation.JointName: CGPoint]
    ) -> [VNHumanBodyPoseObservation.JointName: CGPoint] {
        var result = smoothedJoints
        for (joint, newPt) in joints {
            if let prev = smoothedJoints[joint] {
                result[joint] = CGPoint(
                    x: prev.x + smoothingFactor * (newPt.x - prev.x),
                    y: prev.y + smoothingFactor * (newPt.y - prev.y)
                )
            } else {
                result[joint] = newPt
            }
        }
        for joint in smoothedJoints.keys {
            if joints[joint] == nil { result.removeValue(forKey: joint) }
        }
        smoothedJoints = result
        return result
    }

    // MARK: – Angle smoothing (median filter + outlier removal)

    private var angleHistory: [Double] = []
    private let angleHistorySize = 5

    private func smoothAngle(_ angle: Double) -> Double {
        angleHistory.append(angle)
        if angleHistory.count > angleHistorySize { angleHistory.removeFirst() }
        if angleHistory.count < 3 { return angle }

        let sorted = angleHistory.sorted()
        let median = sorted[sorted.count / 2]

        let mean     = angleHistory.reduce(0, +) / Double(angleHistory.count)
        let variance = angleHistory.map { ($0 - mean) * ($0 - mean) }
            .reduce(0, +) / Double(angleHistory.count)
        let stdDev   = variance.squareRoot()

        let filtered = angleHistory.filter { abs($0 - median) <= 2 * stdDev }
        return filtered.isEmpty ? angle : filtered.reduce(0, +) / Double(filtered.count)
    }

    // MARK: – Rep timing

    private var lastRepTime: Date = .distantPast
    private let minRepInterval: TimeInterval = 0.5

    private func canCountRep() -> Bool {
        Date().timeIntervalSince(lastRepTime) >= minRepInterval
    }

    // MARK: – Coaching banner trigger (warnings/errors only)

    @MainActor
    private func triggerCoaching(_ message: String) {
        coachingMessage  = message
        coachingTrigger += 1
    }

    // MARK: – Horizontal exercise flag

    private var horizontalExercise: Bool {
        currentExercise == "pushup" || currentExercise == "plank"
    }

    // MARK: – Detection (called from sessionQueue)

    func detect(sampleBuffer: CMSampleBuffer) {
        guard let pixelBuffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }

        let primaryOrientation: CGImagePropertyOrientation = .leftMirrored
        let fallbackOrientation: CGImagePropertyOrientation? =
            horizontalExercise ? .upMirrored : nil

        // Try primary orientation
        var joints = tryDetect(pixelBuffer: pixelBuffer,
                               orientation: primaryOrientation) ?? [:]

        // Try fallback if primary is poor
        if joints.count < 6, let fallback = fallbackOrientation,
           let fallbackJoints = tryDetect(pixelBuffer: pixelBuffer, orientation: fallback),
           fallbackJoints.count > joints.count {
            joints = fallbackJoints
        }

        // Adapt threshold based on detection quality
        let jointCount = joints.count
        if jointCount < 5 {
            consecutiveLowFrames += 1
            if consecutiveLowFrames > 10 {
                adaptiveConfidenceThreshold = max(0.35, adaptiveConfidenceThreshold - 0.05)
            }
        } else if jointCount >= 10 {
            consecutiveLowFrames = 0
            adaptiveConfidenceThreshold = min(0.6, adaptiveConfidenceThreshold + 0.02)
        }

        // Capture as immutable let before crossing actor boundary
        let finalJoints = joints

        guard !finalJoints.isEmpty else {
            Task { @MainActor [weak self] in
                self?.detectedJoints = [:]
                self?.feedbackText   = "Stand in frame"
                self?.feedbackColor  = .appTextSecondary
            }
            return
        }

        Task { @MainActor [weak self] in
            self?.analyzeForm(joints: finalJoints)
        }
    }

    // MARK: – Orientation-specific detection attempt

    private func tryDetect(
        pixelBuffer: CVPixelBuffer,
        orientation: CGImagePropertyOrientation
    ) -> [VNHumanBodyPoseObservation.JointName: CGPoint]? {
        let handler = VNImageRequestHandler(
            cvPixelBuffer: pixelBuffer,
            orientation: orientation,
            options: [:]
        )
        do {
            try handler.perform([request])
        } catch {
            return nil
        }
        guard let observation = request.results?.first else { return nil }
        let joints = extractJoints(from: observation)
        return joints.isEmpty ? nil : joints
    }

    // MARK: – Joint extraction

    private func extractJoints(
        from observation: VNHumanBodyPoseObservation
    ) -> [VNHumanBodyPoseObservation.JointName: CGPoint] {
        let names: [VNHumanBodyPoseObservation.JointName] = [
            .leftKnee,  .rightKnee,
            .leftHip,   .rightHip,
            .leftAnkle, .rightAnkle,
            .leftShoulder,  .rightShoulder,
            .leftElbow,     .rightElbow,
            .leftWrist,     .rightWrist,
            .neck, .root,
        ]
        guard let allPoints = try? observation.recognizedPoints(.all) else { return [:] }

        var result: [VNHumanBodyPoseObservation.JointName: CGPoint] = [:]
        for name in names {
            if let pt = allPoints[name], pt.confidence > Float(adaptiveConfidenceThreshold) {
                result[name] = CGPoint(x: pt.location.x, y: 1 - pt.location.y)
            }
        }
        return result
    }

    // MARK: – Form analysis (MainActor) with joint persistence

    @MainActor
    private func analyzeForm(joints: [VNHumanBodyPoseObservation.JointName: CGPoint]) {
        // Update last known joints and reset age for seen joints
        for (joint, point) in joints {
            lastKnownJoints[joint] = point
            jointAgeCounts[joint]  = 0
        }
        // Age out joints not seen this frame
        for joint in lastKnownJoints.keys {
            if joints[joint] == nil {
                jointAgeCounts[joint, default: 0] += 1
                if jointAgeCounts[joint, default: 0] > maxJointAge {
                    lastKnownJoints.removeValue(forKey: joint)
                    jointAgeCounts.removeValue(forKey: joint)
                }
            }
        }

        // Merge: current joints take priority, fill gaps with last known
        var mergedJoints = lastKnownJoints
        for (joint, point) in joints {
            mergedJoints[joint] = point
        }

        guard hasEnoughJoints(mergedJoints, for: currentExercise) else {
            detectedJoints  = [:]
            feedbackText    = exercisePositionHint(for: currentExercise)
            feedbackColor   = .appTextSecondary
            anglePoints     = []
            angleValue      = 0
            formFeedbacks   = []
            primaryFeedback = nil
            return
        }

        let smoothed = smooth(joints: mergedJoints)
        detectedJoints = smoothed
        switch currentExercise {
        case "squat":  analyzeSquat(joints: smoothed)
        case "pushup": analyzePushup(joints: smoothed)
        case "lunge":  analyzeLunge(joints: smoothed)
        case "plank":  analyzePlank(joints: smoothed)
        default:       break
        }
    }

    // MARK: – Per-exercise joint requirements

    private func hasEnoughJoints(
        _ joints: [VNHumanBodyPoseObservation.JointName: CGPoint],
        for exercise: String
    ) -> Bool {
        switch exercise {
        case "pushup":
            let hasShoulders = joints[.leftShoulder] != nil || joints[.rightShoulder] != nil
            let hasElbows    = joints[.leftElbow]    != nil || joints[.rightElbow]    != nil
            let hasWrists    = joints[.leftWrist]    != nil || joints[.rightWrist]    != nil
            let hasHips      = joints[.leftHip]      != nil || joints[.rightHip]      != nil
            return hasShoulders && hasElbows && (hasWrists || hasHips)

        case "plank":
            let hasShoulders = joints[.leftShoulder] != nil || joints[.rightShoulder] != nil
            let hasHips      = joints[.leftHip]      != nil || joints[.rightHip]      != nil
            return hasShoulders && hasHips

        default:
            return joints.count >= 8
        }
    }

    private func exercisePositionHint(for exercise: String) -> String {
        switch exercise {
        case "squat":  return "Stand sideways — full body in frame"
        case "pushup": return "Get in push-up position — side view"
        case "lunge":  return "Step forward — full leg in frame"
        case "plank":  return "Get in plank — side view, full body"
        default:       return "Stand fully in frame"
        }
    }

    // MARK: – Squat (both-sides average)

    @MainActor
    private func analyzeSquat(
        joints: [VNHumanBodyPoseObservation.JointName: CGPoint]
    ) {
        var angles:    [Double]  = []
        var bestAngle: Double    = 180
        var bestHip:   CGPoint?  = nil
        var bestKnee:  CGPoint?  = nil
        var bestAnkle: CGPoint?  = nil

        if let lh = joints[.leftHip], let lk = joints[.leftKnee], let la = joints[.leftAnkle] {
            let a = angleAt(b: lk, from: lh, to: la)
            angles.append(a)
            if a < bestAngle { bestAngle = a; bestHip = lh; bestKnee = lk; bestAnkle = la }
        }
        if let rh = joints[.rightHip], let rk = joints[.rightKnee], let ra = joints[.rightAnkle] {
            let a = angleAt(b: rk, from: rh, to: ra)
            angles.append(a)
            if a < bestAngle { bestAngle = a; bestHip = rh; bestKnee = rk; bestAnkle = ra }
        }

        guard !angles.isEmpty,
              let hip = bestHip, let knee = bestKnee, let ankle = bestAnkle else {
            setFeedback("Stand sideways — full body in frame", .info, angle: 0)
            return
        }

        let avgAngle = smoothAngle(angles.reduce(0, +) / Double(angles.count))
        self.anglePoints = [hip, knee, ankle]
        self.angleValue  = avgAngle
        formAccuracy     = max(0, min(1, (160 - avgAngle) / 70))

        var feedbacks: [FormFeedback] = []

        if avgAngle < 90 {
            feedbacks.append(FormFeedback(
                message: "Perfect squat depth! Keep it up! 🔥",
                severity: .good, angle: avgAngle, targetMin: 80, targetMax: 110
            ))
            isDown = true
        } else if avgAngle < 110 {
            feedbacks.append(FormFeedback(
                message: "Good depth! Push through your heels 💪",
                severity: .good, angle: avgAngle, targetMin: 80, targetMax: 110
            ))
            isDown = true
        } else if avgAngle < 130 {
            let msg = "Go lower! Aim to get your thighs parallel to the floor"
            feedbacks.append(FormFeedback(
                message: msg, severity: .warning, angle: avgAngle, targetMin: 80, targetMax: 110
            ))
            triggerCoaching(msg)
        } else if avgAngle < 150 {
            let msg = "Your squat is too shallow — drive your hips down further"
            feedbacks.append(FormFeedback(
                message: msg, severity: .error, angle: avgAngle, targetMin: 80, targetMax: 110
            ))
            triggerCoaching(msg)
        } else if avgAngle > 160 && isDown && canCountRep() {
            isDown = false
            repCount += 1
            lastRepTime = Date()
            feedbacks.append(FormFeedback(
                message: "Rep \(repCount) ✓",
                severity: .good, angle: avgAngle, targetMin: 160, targetMax: 180
            ))
        } else {
            feedbacks.append(FormFeedback(
                message: "Bend your knees and lower your hips to squat",
                severity: .info, angle: avgAngle, targetMin: 80, targetMax: 110
            ))
        }

        if let ls = joints[.leftShoulder] ?? joints[.rightShoulder] {
            let deviation = abs(ls.x - hip.x)
            if deviation > 0.12 {
                let msg = "Keep your chest up and back straight"
                feedbacks.append(FormFeedback(
                    message: msg, severity: .warning, angle: 0, targetMin: 0, targetMax: 0
                ))
                triggerCoaching(msg)
            }
        }

        let kneeForward = knee.x - ankle.x
        if abs(kneeForward) > 0.08 {
            let msg = "Push your knees out over your toes"
            feedbacks.append(FormFeedback(
                message: msg, severity: .warning, angle: 0, targetMin: 0, targetMax: 0
            ))
            triggerCoaching(msg)
        }

        formFeedbacks   = feedbacks
        primaryFeedback = feedbacks.first
        feedbackText    = feedbacks.first?.message ?? "Squat position"
        feedbackColor   = feedbacks.first?.color ?? .appTextSecondary
    }

    // MARK: – Push-up (both-sides average)

    @MainActor
    private func analyzePushup(
        joints: [VNHumanBodyPoseObservation.JointName: CGPoint]
    ) {
        var angles:       [Double]  = []
        var bestAngle:    Double    = 180
        var bestShoulder: CGPoint?  = nil
        var bestElbow:    CGPoint?  = nil
        var bestWrist:    CGPoint?  = nil

        if let ls = joints[.leftShoulder], let le = joints[.leftElbow], let lw = joints[.leftWrist] {
            let a = angleAt(b: le, from: ls, to: lw)
            angles.append(a)
            if a < bestAngle { bestAngle = a; bestShoulder = ls; bestElbow = le; bestWrist = lw }
        }
        if let rs = joints[.rightShoulder], let re = joints[.rightElbow], let rw = joints[.rightWrist] {
            let a = angleAt(b: re, from: rs, to: rw)
            angles.append(a)
            if a < bestAngle { bestAngle = a; bestShoulder = rs; bestElbow = re; bestWrist = rw }
        }

        guard !angles.isEmpty,
              let shoulder = bestShoulder,
              let elbow    = bestElbow,
              let wrist    = bestWrist else {
            setFeedback("Get in push-up position — side view", .info, angle: 0)
            return
        }

        let avgAngle = smoothAngle(angles.reduce(0, +) / Double(angles.count))
        self.anglePoints = [shoulder, elbow, wrist]
        self.angleValue  = avgAngle
        formAccuracy     = max(0, min(1, (160 - avgAngle) / 70))

        var feedbacks: [FormFeedback] = []

        if avgAngle < 90 {
            feedbacks.append(FormFeedback(
                message: "Excellent depth! Full range of motion! 🔥",
                severity: .good, angle: avgAngle, targetMin: 70, targetMax: 90
            ))
            isDown = true
        } else if avgAngle < 110 {
            let msg = "Lower your chest closer to the floor"
            feedbacks.append(FormFeedback(
                message: msg, severity: .warning, angle: avgAngle, targetMin: 70, targetMax: 90
            ))
            triggerCoaching(msg)
            isDown = true
        } else if avgAngle > 160 && isDown && canCountRep() {
            isDown = false
            repCount += 1
            lastRepTime = Date()
            feedbacks.append(FormFeedback(
                message: "Great push-up! Fully extend your arms at the top 💪",
                severity: .good, angle: avgAngle, targetMin: 160, targetMax: 180
            ))
        } else if !isDown {
            let msg = "Lower your chest closer to the floor"
            feedbacks.append(FormFeedback(
                message: msg, severity: .warning, angle: avgAngle, targetMin: 70, targetMax: 90
            ))
            triggerCoaching(msg)
        }

        if let hip   = joints[.leftHip]   ?? joints[.rightHip],
           let ankle = joints[.leftAnkle] ?? joints[.rightAnkle] {
            let bodyAngle = angleAt(b: hip, from: shoulder, to: ankle)
            if bodyAngle < 155 {
                let msg = "Your hips are sagging — squeeze your core and glutes"
                feedbacks.append(FormFeedback(
                    message: msg, severity: .error, angle: bodyAngle, targetMin: 160, targetMax: 180
                ))
                triggerCoaching(msg)
            } else if bodyAngle < 168 {
                let msg = "Keep your body in a straight line from head to heels"
                feedbacks.append(FormFeedback(
                    message: msg, severity: .warning, angle: bodyAngle, targetMin: 160, targetMax: 180
                ))
                triggerCoaching(msg)
            }
        }

        formFeedbacks   = feedbacks
        primaryFeedback = feedbacks.first
        feedbackText    = feedbacks.first?.message ?? "Push-up position"
        feedbackColor   = feedbacks.first?.color ?? .appTextSecondary
    }

    // MARK: – Lunge (most-bent leg + smoothed angle)

    @MainActor
    private func analyzeLunge(
        joints: [VNHumanBodyPoseObservation.JointName: CGPoint]
    ) {
        var bestAngle: Double   = 180
        var bestHip:   CGPoint? = nil
        var bestKnee:  CGPoint? = nil
        var bestAnkle: CGPoint? = nil

        if let lh = joints[.leftHip], let lk = joints[.leftKnee], let la = joints[.leftAnkle] {
            let a = angleAt(b: lk, from: lh, to: la)
            if a < bestAngle { bestAngle = a; bestHip = lh; bestKnee = lk; bestAnkle = la }
        }
        if let rh = joints[.rightHip], let rk = joints[.rightKnee], let ra = joints[.rightAnkle] {
            let a = angleAt(b: rk, from: rh, to: ra)
            if a < bestAngle { bestAngle = a; bestHip = rh; bestKnee = rk; bestAnkle = ra }
        }

        guard let hip = bestHip, let knee = bestKnee, let ankle = bestAnkle else {
            setFeedback("Side view needed — full leg in frame", .info, angle: 0)
            return
        }

        _ = knee  // used for anglePoints overlay
        let angle = smoothAngle(bestAngle)
        self.anglePoints = [hip, knee, ankle]
        self.angleValue  = angle
        formAccuracy     = max(0, min(1, (160 - angle) / 60))

        var feedbacks: [FormFeedback] = []

        if angle < 95 {
            feedbacks.append(FormFeedback(
                message: "Deep lunge! Excellent range of motion! 🔥",
                severity: .good, angle: angle, targetMin: 80, targetMax: 100
            ))
            isDown = true
        } else if angle < 110 {
            feedbacks.append(FormFeedback(
                message: "Good lunge depth! Keep your front knee stable 💪",
                severity: .good, angle: angle, targetMin: 80, targetMax: 110
            ))
            isDown = true
        } else if angle < 130 {
            let msg = "Lower your back knee toward the floor"
            feedbacks.append(FormFeedback(
                message: msg, severity: .warning, angle: angle, targetMin: 80, targetMax: 110
            ))
            triggerCoaching(msg)
        } else if angle < 150 {
            let msg = "Step further forward and sink your hips lower"
            feedbacks.append(FormFeedback(
                message: msg, severity: .error, angle: angle, targetMin: 80, targetMax: 110
            ))
            triggerCoaching(msg)
        } else if angle > 155 && isDown && canCountRep() {
            isDown = false
            repCount += 1
            lastRepTime = Date()
            feedbacks.append(FormFeedback(
                message: "Rep \(repCount) ✓",
                severity: .good, angle: angle, targetMin: 155, targetMax: 180
            ))
        } else {
            feedbacks.append(FormFeedback(
                message: "Take a big step forward and bend both knees",
                severity: .info, angle: angle, targetMin: 80, targetMax: 110
            ))
        }

        formFeedbacks   = feedbacks
        primaryFeedback = feedbacks.first
        feedbackText    = feedbacks.first?.message ?? "Lunge position"
        feedbackColor   = feedbacks.first?.color ?? .appTextSecondary
    }

    // MARK: – Plank (smoothed body angle)

    @MainActor
    private func analyzePlank(
        joints: [VNHumanBodyPoseObservation.JointName: CGPoint]
    ) {
        let shoulder = joints[.leftShoulder] ?? joints[.rightShoulder]
        let hip      = joints[.leftHip]      ?? joints[.rightHip]
        let ankle    = joints[.leftAnkle]    ?? joints[.rightAnkle]
        let elbow    = joints[.leftElbow]    ?? joints[.rightElbow]

        guard let shoulder, let hip else {
            setFeedback("Get in plank — side view, full body", .info, angle: 0)
            return
        }

        var feedbacks: [FormFeedback] = []

        if let ankle {
            let rawAngle         = angleAt(b: hip, from: shoulder, to: ankle)
            let smoothedHipAngle = smoothAngle(rawAngle)
            self.anglePoints     = [shoulder, hip, ankle]
            self.angleValue      = smoothedHipAngle
            formAccuracy         = max(0, min(1, (smoothedHipAngle - 140) / 40))

            if smoothedHipAngle > 168 {
                feedbacks.append(FormFeedback(
                    message: "Perfect plank! Hold that position! 🔥",
                    severity: .good, angle: smoothedHipAngle, targetMin: 165, targetMax: 180
                ))
            } else if smoothedHipAngle > 158 {
                feedbacks.append(FormFeedback(
                    message: "Almost perfect — tighten your core a little more",
                    severity: .good, angle: smoothedHipAngle, targetMin: 165, targetMax: 180
                ))
            } else if smoothedHipAngle > 148 {
                let msg = "Raise your hips slightly to straighten your body"
                feedbacks.append(FormFeedback(
                    message: msg, severity: .warning, angle: smoothedHipAngle, targetMin: 165, targetMax: 180
                ))
                triggerCoaching(msg)
            } else if hip.y > shoulder.y + 0.05 {
                let msg = "Your hips are dropping — push up through your core"
                feedbacks.append(FormFeedback(
                    message: msg, severity: .error, angle: smoothedHipAngle, targetMin: 165, targetMax: 180
                ))
                triggerCoaching(msg)
            } else {
                let msg = "Lower your hips — your body should be a straight line"
                feedbacks.append(FormFeedback(
                    message: msg, severity: .error, angle: smoothedHipAngle, targetMin: 165, targetMax: 180
                ))
                triggerCoaching(msg)
            }
        }

        if let e = elbow {
            let elbowDeviation = abs(e.x - shoulder.x)
            if elbowDeviation > 0.1 {
                let msg = "Move your elbows directly under your shoulders"
                feedbacks.append(FormFeedback(
                    message: msg, severity: .warning, angle: 0, targetMin: 0, targetMax: 0
                ))
                triggerCoaching(msg)
            }
        }

        formFeedbacks   = feedbacks
        primaryFeedback = feedbacks.first
        feedbackText    = feedbacks.first?.message ?? "Plank position"
        feedbackColor   = feedbacks.first?.color ?? .appTextSecondary
    }

    // MARK: – Feedback helper

    private func setFeedback(_ message: String, _ severity: FeedbackSeverity, angle: Double) {
        let fb = FormFeedback(message: message, severity: severity,
                              angle: angle, targetMin: 0, targetMax: 0)
        formFeedbacks   = [fb]
        primaryFeedback = fb
        feedbackText    = message
        feedbackColor   = fb.color
    }

    // MARK: – Geometry helper

    private func angleAt(b: CGPoint, from a: CGPoint, to c: CGPoint) -> Double {
        let v1       = CGPoint(x: a.x - b.x, y: a.y - b.y)
        let v2       = CGPoint(x: c.x - b.x, y: c.y - b.y)
        let dot      = v1.x * v2.x + v1.y * v2.y
        let mag1     = sqrt(v1.x * v1.x + v1.y * v1.y)
        let mag2     = sqrt(v2.x * v2.x + v2.y * v2.y)
        guard mag1 > 0, mag2 > 0 else { return 0 }
        let cosAngle = min(max(Double(dot / (mag1 * mag2)), -1.0), 1.0)
        return acos(cosAngle) * (180 / .pi)
    }

    // MARK: – Reset

    @MainActor
    func resetReps() {
        repCount                    = 0
        isDown                      = false
        feedbackText                = "Get in position"
        feedbackColor               = .appTextSecondary
        anglePoints                 = []
        angleValue                  = 0
        formAccuracy                = 0.0
        formFeedbacks               = []
        primaryFeedback             = nil
        angleHistory                = []
        lastRepTime                 = .distantPast
        coachingMessage             = ""
        lastKnownJoints             = [:]
        jointAgeCounts              = [:]
        consecutiveLowFrames        = 0
        adaptiveConfidenceThreshold = 0.6
    }
}
