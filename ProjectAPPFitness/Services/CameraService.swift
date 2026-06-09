import AVFoundation
import SwiftUI

class CameraService: NSObject, ObservableObject {

    @Published var isRunning         = false
    @Published var permissionGranted = false

    let session                      = AVCaptureSession()
    var onFrameCaptured: ((CMSampleBuffer, Bool) -> Void)?

    private let videoOutput          = AVCaptureVideoDataOutput()
    private let sessionQueue         = DispatchQueue(label: "fitsphere.camera.session")
    private var frameCount           = 0
    private var mlFrameCount         = 0
    private let frameSkip            = 2   // Vision runs every 3rd frame ≈ 10 fps

    // MARK: – Permission

    func checkPermission() async {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            await MainActor.run { permissionGranted = true }
            setup()
        case .notDetermined:
            let granted = await AVCaptureDevice.requestAccess(for: .video)
            await MainActor.run { permissionGranted = granted }
            if granted { setup() }
        default:
            await MainActor.run { permissionGranted = false }
        }
    }

    // MARK: – Session setup

    func setup() {
        sessionQueue.async { [weak self] in
            guard let self else { return }
            self.session.beginConfiguration()
            // VGA resolution is faster for Vision on older devices and
            // actually improves pose detection accuracy vs 720p
            self.session.sessionPreset = .vga640x480

            guard
                let device = AVCaptureDevice.default(
                    .builtInWideAngleCamera, for: .video, position: .front
                ),
                let input  = try? AVCaptureDeviceInput(device: device),
                self.session.canAddInput(input)
            else {
                self.session.commitConfiguration()
                return
            }
            self.session.addInput(input)

            // Low-light and focus improvements
            do {
                try device.lockForConfiguration()
                if device.isLowLightBoostSupported {
                    device.automaticallyEnablesLowLightBoostWhenAvailable = true
                }
                if device.isFocusModeSupported(.continuousAutoFocus) {
                    device.focusMode = .continuousAutoFocus
                }
                if device.isExposureModeSupported(.continuousAutoExposure) {
                    device.exposureMode = .continuousAutoExposure
                }
                device.unlockForConfiguration()
            } catch {
                print("Camera config error: \(error)")
            }

            self.videoOutput.videoSettings = [
                kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA
            ]
            self.videoOutput.alwaysDiscardsLateVideoFrames = true
            self.videoOutput.setSampleBufferDelegate(self, queue: self.sessionQueue)

            if self.session.canAddOutput(self.videoOutput) {
                self.session.addOutput(self.videoOutput)
            }

            // Video stabilization on the output connection
            if let connection = self.videoOutput.connection(with: .video),
               connection.isVideoStabilizationSupported {
                connection.preferredVideoStabilizationMode = .standard
            }

            self.session.commitConfiguration()
        }
    }

    // MARK: – Lifecycle

    func start() {
        sessionQueue.async { [weak self] in
            guard let self, !self.session.isRunning else { return }
            self.session.startRunning()
            Task { @MainActor [weak self] in self?.isRunning = true }
        }
    }

    func stop() {
        sessionQueue.async { [weak self] in
            guard let self, self.session.isRunning else { return }
            self.session.stopRunning()
            Task { @MainActor [weak self] in self?.isRunning = false }
        }
    }
}

// MARK: – AVCaptureVideoDataOutputSampleBufferDelegate

extension CameraService: AVCaptureVideoDataOutputSampleBufferDelegate {
    func captureOutput(
        _ output: AVCaptureOutput,
        didOutput sampleBuffer: CMSampleBuffer,
        from connection: AVCaptureConnection
    ) {
        frameCount += 1
        guard frameCount % (frameSkip + 1) == 0 else { return }

        mlFrameCount += 1
        let shouldRunML = mlFrameCount % 10 == 0

        onFrameCaptured?(sampleBuffer, shouldRunML)
    }
}
