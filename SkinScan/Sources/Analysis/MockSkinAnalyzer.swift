import CoreGraphics
import Foundation

/// A fixed-result analyzer for SwiftUI previews and unit tests.
struct MockSkinAnalyzer: SkinAnalyzing {
    var result: AnalysisResult = .sample
    var error: SkinAnalysisError?
    /// Optional artificial delay to exercise loading states in previews.
    var delay: Duration = .zero

    func analyze(_ image: CGImage) async throws -> AnalysisResult {
        if delay != .zero {
            try? await Task.sleep(for: delay)
        }
        if let error { throw error }
        return result
    }
}
