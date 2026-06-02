import Foundation

/// A single observation produced by an analyzer: a visible characteristic,
/// where it was noticed, and how strongly the heuristic flagged it.
struct SkinFinding: Identifiable, Equatable {
    let id: UUID
    let condition: SkinCondition
    /// Heuristic strength in `0...1`. This is a confidence in the *observation*,
    /// not a probability of any medical condition.
    let confidence: Double
    let region: FaceRegion

    init(id: UUID = UUID(),
         condition: SkinCondition,
         confidence: Double,
         region: FaceRegion) {
        self.id = id
        self.condition = condition
        self.confidence = max(0, min(1, confidence))
        self.region = region
    }

    /// A short, user-facing label for the confidence level.
    var confidenceLabel: String {
        switch confidence {
        case ..<0.5: return "Slight"
        case ..<0.75: return "Moderate"
        default: return "Noticeable"
        }
    }
}
