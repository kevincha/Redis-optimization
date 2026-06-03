import Foundation

/// The complete output of a single scan: the observations found and the
/// product types suggested for them.
struct AnalysisResult: Identifiable, Equatable {
    let id: UUID
    let date: Date
    let findings: [SkinFinding]
    let recommendations: [ProductRecommendation]

    init(id: UUID = UUID(),
         date: Date = Date(),
         findings: [SkinFinding],
         recommendations: [ProductRecommendation]) {
        self.id = id
        self.date = date
        self.findings = findings
        self.recommendations = recommendations
    }

    /// Average heuristic strength across all findings, in `0...1`.
    var overallConfidence: Double {
        guard !findings.isEmpty else { return 0 }
        return findings.map(\.confidence).reduce(0, +) / Double(findings.count)
    }

    /// The most prominent finding, used for the results headline.
    var headlineFinding: SkinFinding? {
        findings.max(by: { $0.confidence < $1.confidence })
    }
}

extension AnalysisResult {
    /// Deterministic sample used by SwiftUI previews and tests.
    static var sample: AnalysisResult {
        let findings = [
            SkinFinding(condition: .oiliness, confidence: 0.72, region: .tZone),
            SkinFinding(condition: .acne, confidence: 0.58, region: .cheeks),
            SkinFinding(condition: .redness, confidence: 0.41, region: .cheeks)
        ]
        return AnalysisResult(
            findings: findings,
            recommendations: RecommendationEngine.recommendations(for: findings)
        )
    }
}
