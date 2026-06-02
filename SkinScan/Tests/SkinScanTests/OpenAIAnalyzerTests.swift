import XCTest
@testable import SkinScan

/// A stub key provider so tests never touch the Keychain or the network.
private struct StubKeyProvider: APIKeyProviding {
    let key: String?
    func currentKey() -> String? { key }
}

final class OpenAIAnalyzerTests: XCTestCase {

    func testDecodesValidPayloadAndMapsFindings() throws {
        let json = """
        {
          "face_detected": true,
          "findings": [
            {"condition": "oiliness", "confidence": 0.82, "region": "t_zone",
             "observations": ["Visible shine across the forehead and nose."]},
            {"condition": "redness", "confidence": 0.41, "region": "cheeks",
             "observations": []}
          ]
        }
        """
        let payload = try OpenAISkinAnalyzer.decodePayload(from: json)
        XCTAssertTrue(payload.faceDetected)

        let findings = payload.mappedFindings()
        XCTAssertEqual(findings.count, 2)

        let first = try XCTUnwrap(findings.first)
        XCTAssertEqual(first.condition, .oiliness)
        XCTAssertEqual(first.region, .tZone)
        XCTAssertEqual(first.displayObservations.first, "Visible shine across the forehead and nose.")

        // Empty observations fall back to the category's generic notes.
        let second = findings[1]
        XCTAssertEqual(second.condition, .redness)
        XCTAssertEqual(second.displayObservations, SkinCondition.redness.observations)
    }

    func testUnknownConditionsAreDropped() throws {
        let json = #"{"face_detected": true, "findings": [{"condition": "aliens", "confidence": 0.9, "region": "overall"}]}"#
        let payload = try OpenAISkinAnalyzer.decodePayload(from: json)
        XCTAssertTrue(payload.faceDetected)
        XCTAssertTrue(payload.mappedFindings().isEmpty)
    }

    func testInvalidJSONThrowsInvalidResponse() {
        XCTAssertThrowsError(try OpenAISkinAnalyzer.decodePayload(from: "definitely not json")) { error in
            XCTAssertEqual(error as? SkinAnalysisError, .invalidResponse)
        }
    }

    func testMissingKeyThrowsBeforeNetwork() async {
        let analyzer = OpenAISkinAnalyzer(apiKeyProvider: StubKeyProvider(key: nil))
        let image = AnalyzerTests.solidColorImage(width: 8, height: 8, red: 0, green: 0, blue: 0)
        do {
            _ = try await analyzer.analyze(image)
            XCTFail("Expected .missingAPIKey when no key is configured.")
        } catch let error as SkinAnalysisError {
            XCTAssertEqual(error, .missingAPIKey)
        } catch {
            XCTFail("Unexpected error: \(error)")
        }
    }

    func testConditionAPIKeyRoundTrips() {
        for condition in SkinCondition.allCases {
            XCTAssertEqual(SkinCondition(apiKey: condition.apiKey), condition)
        }
    }

    func testRegionAPIKeyRoundTrips() {
        for region in FaceRegion.allCases {
            XCTAssertEqual(FaceRegion(apiKey: region.apiKey), region)
        }
    }

    func testConditionAPIKeyAcceptsSynonyms() {
        XCTAssertEqual(SkinCondition(apiKey: "Breakouts"), .acne)
        XCTAssertEqual(SkinCondition(apiKey: "hyperpigmentation"), .darkSpots)
        XCTAssertNil(SkinCondition(apiKey: "unknown-thing"))
    }
}
