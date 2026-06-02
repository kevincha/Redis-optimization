import CoreGraphics
import Foundation
import Vision

/// A transparent, fully on-device analyzer.
///
/// Pipeline:
/// 1. Detect the largest face with Vision. If none, throw `.noFaceDetected`.
/// 2. Downscale the image into a `PixelGrid`.
/// 3. Sample symmetric cheek regions plus the whole face, and derive a few
///    simple statistics (redness, brightness, texture).
/// 4. Turn those statistics into `SkinFinding`s using documented thresholds,
///    then map them to product types via `RecommendationEngine`.
///
/// The thresholds below are a reasonable starting point, **not** clinically
/// calibrated values. They are deliberately easy to tune and are the obvious
/// thing to replace with a trained Core ML model (see `SkinAnalyzing`).
struct HeuristicSkinAnalyzer: SkinAnalyzing {

    /// Tunable cut-offs for each heuristic. Exposed for tests and calibration.
    struct Thresholds {
        var redness: Double = 16
        var oiliness: Double = 178
        var texture: Double = 24
        var drynessLuminance: Double = 112
        var drynessTexture: Double = 13
        static let `default` = Thresholds()
    }

    var thresholds: Thresholds = .default

    func analyze(_ image: CGImage) async throws -> AnalysisResult {
        let faceBox = try await detectLargestFace(in: image)
        guard let grid = PixelGrid(image: image) else {
            throw SkinAnalysisError.imageProcessingFailed
        }
        let findings = computeFindings(grid: grid, normalizedFaceBox: faceBox)
        let recommendations = RecommendationEngine.recommendations(for: findings)
        return AnalysisResult(findings: findings, recommendations: recommendations)
    }

    // MARK: - Face detection

    /// Returns the largest detected face's bounding box in Vision's normalized,
    /// bottom-left-origin coordinate space.
    private func detectLargestFace(in image: CGImage) async throws -> CGRect {
        try await withCheckedThrowingContinuation { continuation in
            let request = VNDetectFaceRectanglesRequest()
            let handler = VNImageRequestHandler(cgImage: image, orientation: .up, options: [:])
            do {
                try handler.perform([request])
                let largest = request.results?
                    .max(by: { lhs, rhs in
                        lhs.boundingBox.width * lhs.boundingBox.height
                            < rhs.boundingBox.width * rhs.boundingBox.height
                    })
                guard let face = largest else {
                    continuation.resume(throwing: SkinAnalysisError.noFaceDetected)
                    return
                }
                continuation.resume(returning: face.boundingBox)
            } catch {
                continuation.resume(throwing: error)
            }
        }
    }

    // MARK: - Heuristics

    private func computeFindings(grid: PixelGrid, normalizedFaceBox box: CGRect) -> [SkinFinding] {
        let w = Double(grid.width)
        let h = Double(grid.height)

        // Convert Vision's normalized, bottom-left box into the grid's top-left
        // pixel space.
        let faceRect = CGRect(
            x: box.minX * w,
            y: (1.0 - box.maxY) * h,
            width: box.width * w,
            height: box.height * h
        )

        // Cheeks: a horizontal band across the vertical middle of the face,
        // split left/right. Symmetric, so any vertical flip is harmless.
        let bandY = faceRect.minY + faceRect.height * 0.45
        let bandHeight = faceRect.height * 0.30
        let leftCheek = CGRect(x: faceRect.minX + faceRect.width * 0.08,
                               y: bandY,
                               width: faceRect.width * 0.30,
                               height: bandHeight)
        let rightCheek = CGRect(x: faceRect.minX + faceRect.width * 0.62,
                                y: bandY,
                                width: faceRect.width * 0.30,
                                height: bandHeight)

        let left = grid.averageColor(in: leftCheek)
        let right = grid.averageColor(in: rightCheek)
        let cheek = (r: (left.r + right.r) / 2,
                     g: (left.g + right.g) / 2,
                     b: (left.b + right.b) / 2)

        let face = grid.averageColor(in: faceRect)
        let faceLuminance = 0.299 * face.r + 0.587 * face.g + 0.114 * face.b
        let texture = (grid.luminanceStdDev(in: leftCheek)
            + grid.luminanceStdDev(in: rightCheek)) / 2

        var findings: [SkinFinding] = []

        // Redness: red channel elevated relative to green/blue on the cheeks.
        let redness = cheek.r - (cheek.g + cheek.b) / 2
        if redness > thresholds.redness {
            let confidence = 0.4 + (redness - thresholds.redness) / 60
            findings.append(SkinFinding(condition: .redness, confidence: confidence, region: .cheeks))
        }

        // Oiliness: a bright face with specular shine reads as high luminance.
        if faceLuminance > thresholds.oiliness {
            let confidence = 0.4 + (faceLuminance - thresholds.oiliness) / 60
            findings.append(SkinFinding(condition: .oiliness, confidence: confidence, region: .tZone))
        }

        // Texture / breakouts: high local luminance variation on the cheeks.
        if texture > thresholds.texture {
            let confidence = 0.4 + (texture - thresholds.texture) / 40
            findings.append(SkinFinding(condition: .acne, confidence: confidence, region: .cheeks))
        }

        // Dryness / dullness: a dim, flat-looking face (low luminance and low
        // texture) is a rough proxy for dryness.
        if faceLuminance < thresholds.drynessLuminance && texture < thresholds.drynessTexture {
            findings.append(SkinFinding(condition: .dryness, confidence: 0.5, region: .overall))
        }

        if findings.isEmpty {
            findings.append(SkinFinding(condition: .clear, confidence: 0.7, region: .overall))
        }

        return findings.sorted { $0.confidence > $1.confidence }
    }
}
