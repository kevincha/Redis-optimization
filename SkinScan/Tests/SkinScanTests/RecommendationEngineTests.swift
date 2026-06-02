import XCTest
@testable import SkinScan

final class RecommendationEngineTests: XCTestCase {

    func testAlwaysIncludesCleanserAndSunscreen() {
        let recs = RecommendationEngine.recommendations(for: [])
        let categories = recs.map(\.category)
        XCTAssertTrue(categories.contains { $0.localizedCaseInsensitiveContains("cleanser") })
        XCTAssertTrue(categories.contains { $0.localizedCaseInsensitiveContains("sunscreen") })
    }

    func testAcneFindingAddsSalicylicAcid() {
        let findings = [SkinFinding(condition: .acne, confidence: 0.6, region: .cheeks)]
        let recs = RecommendationEngine.recommendations(for: findings)
        XCTAssertTrue(
            recs.contains { $0.category.localizedCaseInsensitiveContains("salicylic") },
            "An acne observation should suggest a salicylic-acid product."
        )
    }

    func testRednessFindingAddsSoothingSerum() {
        let findings = [SkinFinding(condition: .redness, confidence: 0.5, region: .cheeks)]
        let recs = RecommendationEngine.recommendations(for: findings)
        XCTAssertTrue(recs.contains { $0.category.localizedCaseInsensitiveContains("soothing") })
    }

    func testNoMedicalOrPrescriptionLanguage() {
        // Map every possible condition and assert we never imply a prescription.
        let findings = SkinCondition.allCases.map {
            SkinFinding(condition: $0, confidence: 0.5, region: .overall)
        }
        let recs = RecommendationEngine.recommendations(for: findings)
        let banned = ["prescription", "antibiotic", "diagnos", "cure", "retinoid (prescription)"]
        for rec in recs {
            let haystack = (rec.category + " " + rec.reason).lowercased()
            for word in banned {
                XCTAssertFalse(haystack.contains(word), "Recommendation should avoid medical term '\(word)'.")
            }
        }
    }

    func testRecommendationsAreStableForSameInput() {
        let findings = [SkinFinding(condition: .oiliness, confidence: 0.7, region: .tZone)]
        let first = RecommendationEngine.recommendations(for: findings).map(\.category)
        let second = RecommendationEngine.recommendations(for: findings).map(\.category)
        XCTAssertEqual(first, second)
    }
}
