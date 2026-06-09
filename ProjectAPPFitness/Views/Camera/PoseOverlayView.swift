import SwiftUI
import Vision

struct PoseOverlayView: View {
    let joints:        [VNHumanBodyPoseObservation.JointName: CGPoint]
    let size:          CGSize
    let feedbackColor: Color
    var anglePoints:   [CGPoint]? = nil
    var angleValue:    Double?    = nil

    private let torsoColor: Color = Color(hex: "#FF9933")
    private let armsColor:  Color = Color(hex: "#99FF33")
    private let legsColor:  Color = Color(hex: "#FF3399")
    private let angleColor: Color = Color(hex: "#FFFF00")

    private static let connections: [(
        VNHumanBodyPoseObservation.JointName,
        VNHumanBodyPoseObservation.JointName,
        String
    )] = [
        (.leftShoulder,  .rightShoulder, "torso"),
        (.leftShoulder,  .leftHip,       "torso"),
        (.rightShoulder, .rightHip,      "torso"),
        (.leftHip,       .rightHip,      "torso"),
        (.neck,          .leftShoulder,  "torso"),
        (.neck,          .rightShoulder, "torso"),
        (.leftShoulder,  .leftElbow,     "arms"),
        (.leftElbow,     .leftWrist,     "arms"),
        (.rightShoulder, .rightElbow,    "arms"),
        (.rightElbow,    .rightWrist,    "arms"),
        (.leftHip,       .leftKnee,      "legs"),
        (.leftKnee,      .leftAnkle,     "legs"),
        (.rightHip,      .rightKnee,     "legs"),
        (.rightKnee,     .rightAnkle,    "legs"),
    ]

    private var lineWidth: CGFloat { max(2.5, size.width / 640 * 3.5) }
    private var dotRadius: CGFloat { max(5,   size.width / 640 * 7.0) }

    var body: some View {
        Canvas { context, _ in
            drawConnections(context: context)
            drawJoints(context: context)
            if let pts = anglePoints, pts.count == 3,
               let angle = angleValue {
                drawAngle(context: context, points: pts, angle: angle)
            }
        }
        .allowsHitTesting(false)
    }

    private func drawConnections(context: GraphicsContext) {
        for (a, b, part) in Self.connections {
            guard let ptA = screenPoint(for: a),
                  let ptB = screenPoint(for: b) else { continue }
            var path = Path()
            path.move(to: ptA)
            path.addLine(to: ptB)
            let col = partColor(for: part)
            context.stroke(path, with: .color(col.opacity(0.25)), lineWidth: lineWidth * 2.5)
            context.stroke(path, with: .color(col.opacity(0.9)),  lineWidth: lineWidth)
        }
    }

    private func drawJoints(context: GraphicsContext) {
        let torsoSet: Set<VNHumanBodyPoseObservation.JointName> =
            [.leftShoulder, .rightShoulder, .leftHip, .rightHip, .neck]
        let armSet: Set<VNHumanBodyPoseObservation.JointName> =
            [.leftElbow, .leftWrist, .rightElbow, .rightWrist]

        for (joint, norm) in joints {
            let pt  = CGPoint(x: norm.x * size.width, y: norm.y * size.height)
            let col: Color = torsoSet.contains(joint) ? torsoColor
                           : armSet.contains(joint)   ? armsColor
                           : legsColor

            let outer = CGRect(x: pt.x - dotRadius - 2, y: pt.y - dotRadius - 2,
                               width: (dotRadius + 2) * 2, height: (dotRadius + 2) * 2)
            context.stroke(Path(ellipseIn: outer), with: .color(col.opacity(0.5)), lineWidth: 1.5)

            let inner = CGRect(x: pt.x - dotRadius, y: pt.y - dotRadius,
                               width: dotRadius * 2, height: dotRadius * 2)
            context.fill(Path(ellipseIn: inner), with: .color(col))
        }
    }

    private func drawAngle(context: GraphicsContext, points: [CGPoint], angle: Double) {
        let pt1 = CGPoint(x: points[0].x * size.width, y: points[0].y * size.height)
        let pt2 = CGPoint(x: points[1].x * size.width, y: points[1].y * size.height)
        let pt3 = CGPoint(x: points[2].x * size.width, y: points[2].y * size.height)

        var path = Path()
        path.move(to: pt1)
        path.addLine(to: pt2)
        path.addLine(to: pt3)
        context.stroke(path, with: .color(angleColor.opacity(0.9)), lineWidth: lineWidth * 0.8)

        let cr = CGRect(x: pt2.x - dotRadius * 1.2, y: pt2.y - dotRadius * 1.2,
                        width: dotRadius * 2.4,      height: dotRadius * 2.4)
        context.fill(Path(ellipseIn: cr), with: .color(angleColor))

        var textPt = CGPoint(x: pt2.x + 12, y: pt2.y - 20)
        if textPt.y < 20 { textPt.y = pt2.y + 30 }
        let fontSize = max(13.0, Double(size.width) / 640 * 16)
        let label = Text("\(Int(angle))°")
            .font(.system(size: fontSize, weight: .bold))
            .foregroundColor(.yellow)
        context.draw(label, at: textPt)
    }

    private func screenPoint(for joint: VNHumanBodyPoseObservation.JointName) -> CGPoint? {
        guard let p = joints[joint] else { return nil }
        return CGPoint(x: p.x * size.width, y: p.y * size.height)
    }

    private func partColor(for part: String) -> Color {
        switch part {
        case "torso": return torsoColor
        case "arms":  return armsColor
        case "legs":  return legsColor
        default:      return torsoColor
        }
    }
}
