import SwiftUI
import AVFoundation

struct CameraPreviewView: UIViewRepresentable {
    let session: AVCaptureSession

    func makeUIView(context: Context) -> UIView {
        #if targetEnvironment(simulator)
        return SimulatorPlaceholderView()
        #else
        let view = PreviewContainerView()
        view.backgroundColor = .black
        let layer = AVCaptureVideoPreviewLayer(session: session)
        layer.videoGravity = .resizeAspectFill
        layer.frame = view.bounds
        view.layer.addSublayer(layer)
        view.previewLayer = layer
        return view
        #endif
    }

    func updateUIView(_ uiView: UIView, context: Context) {
        #if targetEnvironment(simulator)
        return
        #else
        guard let container = uiView as? PreviewContainerView else { return }
        container.previewLayer?.frame = container.bounds
        #endif
    }
}

// MARK: – Orientation-aware preview container

private final class PreviewContainerView: UIView {
    var previewLayer: AVCaptureVideoPreviewLayer?

    override func layoutSubviews() {
        super.layoutSubviews()
        previewLayer?.frame = bounds
        guard let connection = previewLayer?.connection,
              connection.isVideoOrientationSupported else { return }
        switch UIDevice.current.orientation {
        case .landscapeLeft:       connection.videoOrientation = .landscapeRight
        case .landscapeRight:      connection.videoOrientation = .landscapeLeft
        case .portraitUpsideDown:  connection.videoOrientation = .portraitUpsideDown
        default:                   connection.videoOrientation = .portrait
        }
    }
}

// MARK: – Simulator placeholder

private final class SimulatorPlaceholderView: UIView {
    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = UIColor(red: 0.10, green: 0.10, blue: 0.10, alpha: 1)

        let icon = UIImageView(image: UIImage(systemName: "figure.strengthtraining.traditional"))
        icon.tintColor = UIColor(red: 0.063, green: 0.725, blue: 0.506, alpha: 1)
        icon.contentMode = .scaleAspectFit
        icon.translatesAutoresizingMaskIntoConstraints = false

        let title = UILabel()
        title.text = "Camera not available in Simulator"
        title.textColor = UIColor(red: 0.612, green: 0.639, blue: 0.686, alpha: 1)
        title.font = UIFont.systemFont(ofSize: 15, weight: .medium)
        title.textAlignment = .center
        title.translatesAutoresizingMaskIntoConstraints = false

        let subtitle = UILabel()
        subtitle.text = "Run on a real device to use Form Check"
        subtitle.textColor = UIColor(red: 0.612, green: 0.639, blue: 0.686, alpha: 1)
        subtitle.font = UIFont.systemFont(ofSize: 13)
        subtitle.textAlignment = .center
        subtitle.translatesAutoresizingMaskIntoConstraints = false

        let stack = UIStackView(arrangedSubviews: [icon, title, subtitle])
        stack.axis = .vertical
        stack.alignment = .center
        stack.spacing = 12
        stack.translatesAutoresizingMaskIntoConstraints = false
        addSubview(stack)

        NSLayoutConstraint.activate([
            icon.widthAnchor.constraint(equalToConstant: 72),
            icon.heightAnchor.constraint(equalToConstant: 72),
            stack.centerXAnchor.constraint(equalTo: centerXAnchor),
            stack.centerYAnchor.constraint(equalTo: centerYAnchor),
            stack.leadingAnchor.constraint(greaterThanOrEqualTo: leadingAnchor, constant: 32),
            stack.trailingAnchor.constraint(lessThanOrEqualTo: trailingAnchor, constant: -32),
        ])
    }

    required init?(coder: NSCoder) { fatalError() }
}
