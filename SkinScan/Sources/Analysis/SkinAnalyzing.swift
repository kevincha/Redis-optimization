import CoreGraphics
import Foundation

/// Anything that can turn a captured image into an ``AnalysisResult``.
///
/// The app depends on this protocol rather than a concrete type, so the
/// analysis backend is fully swappable. Two implementations ship today:
///
/// - ``HeuristicSkinAnalyzer`` — a transparent, on-device baseline that uses
///   Apple Vision for face detection and Core Graphics pixel sampling for the
///   observations. No model file, no network.
/// - ``MockSkinAnalyzer`` — returns a fixed result, for previews and tests.
///
/// To plug in a trained model, create a new type conforming to this protocol
/// that runs a `VNCoreMLRequest` against your `.mlmodel`, map its outputs to
/// ``SkinFinding`` values, and pass it to `ScanViewModel(analyzer:)`. Nothing
/// else in the app needs to change.
protocol SkinAnalyzing {
    /// Analyze a single image and return observations + recommendations.
    /// - Throws: ``SkinAnalysisError`` when no face is found or the image can't
    ///   be processed.
    func analyze(_ image: CGImage) async throws -> AnalysisResult
}

/// Errors surfaced to the user during analysis.
enum SkinAnalysisError: LocalizedError, Equatable {
    case noFaceDetected
    case imageProcessingFailed

    var errorDescription: String? {
        switch self {
        case .noFaceDetected:
            return "No face detected. Center your face in the frame with even lighting, then try again."
        case .imageProcessingFailed:
            return "This image couldn't be processed. Please try another photo."
        }
    }
}
