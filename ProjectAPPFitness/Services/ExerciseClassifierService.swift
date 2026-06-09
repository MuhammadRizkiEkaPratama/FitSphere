import Vision
import CoreML
import AVFoundation
import Foundation

class ExerciseClassifierService: ObservableObject {

    @Published var classifiedExercise = "unknown"
    @Published var confidence: Double  = 0.0
    @Published var isMLAvailable       = false

    private var mlModel: VNCoreMLModel? = nil

    var classificationSource: String {
        isMLAvailable ? "Core ML" : "Vision Rules"
    }

    init() {
        loadMLModel()
    }

    // MARK: – Model loading

    func loadMLModel() {
        guard
            let url      = Bundle.main.url(forResource: "ExerciseClassifier", withExtension: "mlmodelc"),
            let coreModel = try? MLModel(contentsOf: url),
            let vnModel  = try? VNCoreMLModel(for: coreModel)
        else {
            isMLAvailable = false
            return
        }
        mlModel       = vnModel
        isMLAvailable = true
    }

    // MARK: – Approach A: rule-based classification

    func classify(
        joints: [VNHumanBodyPoseObservation.JointName: CGPoint]
    ) -> (exercise: String, confidence: Double) {
        guard joints.count >= 6 else {
            publish(exercise: "unknown", conf: 0.0)
            return ("unknown", 0.0)
        }

        let kneeAngle  = computeAngle(
            b: joints[.leftKnee]      ?? joints[.rightKnee],
            a: joints[.leftHip]       ?? joints[.rightHip],
            c: joints[.leftAnkle]     ?? joints[.rightAnkle])

        let elbowAngle = computeAngle(
            b: joints[.leftElbow]     ?? joints[.rightElbow],
            a: joints[.leftShoulder]  ?? joints[.rightShoulder],
            c: joints[.leftWrist]     ?? joints[.rightWrist])

        let hipAngle   = computeAngle(
            b: joints[.leftHip]       ?? joints[.rightHip],
            a: joints[.leftShoulder]  ?? joints[.rightShoulder],
            c: joints[.leftKnee]      ?? joints[.rightKnee])

        let shoulder = joints[.leftShoulder] ?? joints[.rightShoulder]
        let hip      = joints[.leftHip]      ?? joints[.rightHip]
        let ankle    = joints[.leftAnkle]    ?? joints[.rightAnkle]

        let upperBodyHoriz: Bool
        if let s = shoulder, let h = hip       { upperBodyHoriz = abs(s.y - h.y) < 0.15 }
        else                                   { upperBodyHoriz = false }

        let fullBodyHoriz: Bool
        if let s = shoulder, let a = ankle     { fullBodyHoriz  = abs(s.y - a.y) < 0.20 }
        else                                   { fullBodyHoriz  = false }

        let bodyVertical: Bool
        if let s = shoulder, let a = ankle     { bodyVertical   = abs(s.y - a.y) > 0.40 }
        else                                   { bodyVertical   = false }

        let result: (String, Double)

        if let k = kneeAngle, let h = hipAngle, k < 120, h < 100 {
            result = ("squat",          0.92)
        } else if let k = kneeAngle, k >= 120, k < 160 {
            result = ("squat_partial",  0.75)
        } else if let e = elbowAngle, e < 120, upperBodyHoriz {
            result = ("pushup",         0.90)
        } else if let e = elbowAngle, e < 160, upperBodyHoriz {
            result = ("pushup_partial", 0.72)
        } else if fullBodyHoriz, let e = elbowAngle, e > 160 {
            result = ("plank",          0.85)
        } else if let k = kneeAngle, k > 160, bodyVertical {
            result = ("standing",       0.95)
        } else {
            result = ("unknown",        0.0)
        }

        publish(exercise: result.0, conf: result.1)
        return result
    }

    // MARK: – Approach B: Core ML (+ rule-based fallback)

    func classifyWithML(sampleBuffer: CMSampleBuffer) async {
        guard let pixelBuffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }
        let handler = VNImageRequestHandler(
            cvPixelBuffer: pixelBuffer,
            orientation: .leftMirrored,
            options: [:]
        )

        if let mlModel {
            let request = VNCoreMLRequest(model: mlModel)
            do {
                try handler.perform([request])
                guard let result = request.results?.first as? VNClassificationObservation else { return }
                await MainActor.run {
                    classifiedExercise = result.identifier
                    confidence         = Double(result.confidence)
                }
            } catch { }
        } else {
            // No .mlmodel yet — extract joints and use rule-based classifier
            let poseRequest = VNDetectHumanBodyPoseRequest()
            do {
                try handler.perform([poseRequest])
                guard let observation = poseRequest.results?.first else { return }
                _ = classify(joints: extractJoints(from: observation))
            } catch { }
        }
    }

    // MARK: – Private helpers

    private func publish(exercise: String, conf: Double) {
        Task { @MainActor [weak self] in
            self?.classifiedExercise = exercise
            self?.confidence         = conf
        }
    }

    private func computeAngle(b: CGPoint?, a: CGPoint?, c: CGPoint?) -> Double? {
        guard let b, let a, let c else { return nil }
        let v1  = CGPoint(x: a.x - b.x, y: a.y - b.y)
        let v2  = CGPoint(x: c.x - b.x, y: c.y - b.y)
        let dot = v1.x * v2.x + v1.y * v2.y
        let m1  = sqrt(v1.x * v1.x + v1.y * v1.y)
        let m2  = sqrt(v2.x * v2.x + v2.y * v2.y)
        guard m1 > 0, m2 > 0 else { return nil }
        let cos = min(max(Double(dot / (m1 * m2)), -1.0), 1.0)
        return acos(cos) * (180 / .pi)
    }

    private func extractJoints(
        from observation: VNHumanBodyPoseObservation
    ) -> [VNHumanBodyPoseObservation.JointName: CGPoint] {
        let names: [VNHumanBodyPoseObservation.JointName] = [
            .leftKnee, .rightKnee, .leftHip, .rightHip,
            .leftAnkle, .rightAnkle, .leftShoulder, .rightShoulder,
            .leftElbow, .rightElbow, .leftWrist, .rightWrist,
            .neck, .root,
        ]
        guard let all = try? observation.recognizedPoints(.all) else { return [:] }
        var result: [VNHumanBodyPoseObservation.JointName: CGPoint] = [:]
        for name in names {
            if let pt = all[name], pt.confidence > 0.5 {
                result[name] = CGPoint(x: pt.location.x, y: 1 - pt.location.y)
            }
        }
        return result
    }
}
