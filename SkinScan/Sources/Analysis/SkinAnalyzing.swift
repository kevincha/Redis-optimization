import CoreGraphics
import Foundation

/// Anything that can turn a captured image into an ``AnalysisResult``.
///
/// The app depends on this protocol rather than a concrete type, so the
/// analysis backend is fully swappable. Two implementations ship today:
///
/// - ``OpenAISkinAnalyzer`` — sends the photo to OpenAI's multimodal (vision)
///   API and parses a structured response. This is the default in the app.
/// - ``HeuristicSkinAnalyzer`` — a transparent, fully on-device baseline that
///   uses Apple Vision + Core Graphics. Useful offline and as a fallback.
/// - ``MockSkinAnalyzer`` — returns a fixed result, for previews and tests.
///
/// Because everything depends on this protocol, swapping the recognition
/// backend is a one-line change in `ScanView` — pass a different analyzer to
/// `ScanViewModel(analyzer:)`. Nothing else in the app needs to change.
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
    case missingAPIKey
    case requestFailed(String)
    case invalidResponse

    var errorDescription: String? {
        switch self {
        case .noFaceDetected:
            return "No face detected. Center your face in the frame with even lighting, then try again."
        case .imageProcessingFailed:
            return "This image couldn't be processed. Please try another photo."
        case .missingAPIKey:
            return "No OpenAI API key set. Add one in Settings to analyze photos."
        case .requestFailed(let message):
            return "The analysis request failed: \(message)"
        case .invalidResponse:
            return "The analysis service returned an unexpected response. Please try again."
        }
    }
}
