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
    /// Image-specific notes supplied by the analyzer (e.g. the LLM). When nil or
    /// empty, the generic notes for the category are shown instead.
    let customObservations: [String]?

    init(id: UUID = UUID(),
         condition: SkinCondition,
         confidence: Double,
         region: FaceRegion,
         customObservations: [String]? = nil) {
        self.id = id
        self.condition = condition
        self.confidence = max(0, min(1, confidence))
        self.region = region
        self.customObservations = customObservations
    }

    /// The observations to display: analyzer-supplied notes if present,
    /// otherwise the generic notes for the category.
    var displayObservations: [String] {
        if let custom = customObservations, !custom.isEmpty {
            return custom
        }
        return condition.observations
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
