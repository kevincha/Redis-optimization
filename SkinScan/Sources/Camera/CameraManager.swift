import AVFoundation
import CoreGraphics
import Foundation

/// Wraps an `AVCaptureSession` configured for front-camera still capture and
/// exposes a small, async-friendly API to SwiftUI.
@MainActor
final class CameraManager: NSObject, ObservableObject {

    enum CameraError: LocalizedError {
        case unauthorized
        case configurationFailed
        case captureFailed

        var errorDescription: String? {
            switch self {
            case .unauthorized:
                return "Camera access isn't enabled. You can turn it on in Settings, or choose a photo instead."
            case .configurationFailed:
                return "The camera couldn't be set up on this device. Try choosing a photo instead."
            case .captureFailed:
                return "Capturing the photo failed. Please try again."
            }
        }
    }

    @Published private(set) var authorizationStatus: AVAuthorizationStatus
    @Published private(set) var isConfigured = false

    let session = AVCaptureSession()
    private let photoOutput = AVCapturePhotoOutput()
    private let sessionQueue = DispatchQueue(label: "com.kevincha.skinscan.camera.session")

    /// Held for the lifetime of an in-flight capture so the delegate isn't
    /// deallocated before the photo completes.
    private var activeDelegate: PhotoCaptureDelegate?

    override init() {
        authorizationStatus = AVCaptureDevice.authorizationStatus(for: .video)
        super.init()
    }

    var isAuthorized: Bool { authorizationStatus == .authorized }

    /// Whether the system has permanently denied access (so we should point the
    /// user at Settings rather than re-prompt).
    var isAccessDenied: Bool {
        authorizationStatus == .denied || authorizationStatus == .restricted
    }

    /// Prompt for camera access if the user hasn't been asked yet.
    func requestAccessIfNeeded() async {
        if authorizationStatus == .notDetermined {
            let granted = await AVCaptureDevice.requestAccess(for: .video)
            authorizationStatus = granted ? .authorized : .denied
        } else {
            authorizationStatus = AVCaptureDevice.authorizationStatus(for: .video)
        }
    }

    /// Configure inputs/outputs once, off the main thread.
    func configureIfNeeded() {
        guard isAuthorized, !isConfigured else { return }
        sessionQueue.async { [weak self] in
            self?.configureSession()
        }
    }

    func start() {
        guard isAuthorized else { return }
        sessionQueue.async { [weak self] in
            guard let self, !self.session.isRunning else { return }
            self.session.startRunning()
        }
    }

    func stop() {
        sessionQueue.async { [weak self] in
            guard let self, self.session.isRunning else { return }
            self.session.stopRunning()
        }
    }

    /// Capture a single still and return it as a `CGImage`.
    func capturePhoto() async throws -> CGImage {
        guard isAuthorized else { throw CameraError.unauthorized }
        guard isConfigured else { throw CameraError.configurationFailed }

        return try await withCheckedThrowingContinuation { continuation in
            let delegate = PhotoCaptureDelegate { [weak self] result in
                continuation.resume(with: result)
                self?.activeDelegate = nil
            }
            self.activeDelegate = delegate

            let settings = AVCapturePhotoSettings()
            sessionQueue.async { [weak self] in
                self?.photoOutput.capturePhoto(with: settings, delegate: delegate)
            }
        }
    }

    // MARK: - Private

    /// Must run on `sessionQueue`.
    private func configureSession() {
        session.beginConfiguration()
        session.sessionPreset = .photo
        defer { session.commitConfiguration() }

        guard
            let device = AVCaptureDevice.default(.builtInWideAngleCamera,
                                                 for: .video,
                                                 position: .front),
            let input = try? AVCaptureDeviceInput(device: device),
            session.canAddInput(input)
        else { return }
        session.addInput(input)

        guard session.canAddOutput(photoOutput) else { return }
        session.addOutput(photoOutput)

        Task { @MainActor in self.isConfigured = true }
    }
}

/// Bridges the delegate-based `AVCapturePhotoCaptureDelegate` callback into a
/// `Result` completion.
private final class PhotoCaptureDelegate: NSObject, AVCapturePhotoCaptureDelegate {
    private let completion: (Result<CGImage, Error>) -> Void

    init(completion: @escaping (Result<CGImage, Error>) -> Void) {
        self.completion = completion
    }

    func photoOutput(_ output: AVCapturePhotoOutput,
                     didFinishProcessingPhoto photo: AVCapturePhoto,
                     error: Error?) {
        if let error {
            completion(.failure(error))
            return
        }
        guard let cgImage = photo.cgImageRepresentation() else {
            completion(.failure(CameraManager.CameraError.captureFailed))
            return
        }
        completion(.success(cgImage))
    }
}
