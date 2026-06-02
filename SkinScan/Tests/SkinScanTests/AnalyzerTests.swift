import CoreGraphics
import XCTest
@testable import SkinScan

final class AnalyzerTests: XCTestCase {

    /// A blank, faceless image should be rejected with `.noFaceDetected`.
    func testHeuristicAnalyzerRejectsFacelessImage() async {
        let image = Self.solidColorImage(width: 256, height: 256,
                                         red: 200, green: 180, blue: 160)
        let analyzer = HeuristicSkinAnalyzer()
        do {
            _ = try await analyzer.analyze(image)
            XCTFail("Expected a faceless image to throw .noFaceDetected.")
        } catch let error as SkinAnalysisError {
            XCTAssertEqual(error, .noFaceDetected)
        } catch {
            XCTFail("Unexpected error: \(error)")
        }
    }

    func testMockAnalyzerReturnsConfiguredResult() async throws {
        let analyzer = MockSkinAnalyzer(result: .sample)
        let image = Self.solidColorImage(width: 8, height: 8, red: 0, green: 0, blue: 0)
        let result = try await analyzer.analyze(image)
        XCTAssertEqual(result, .sample)
        XCTAssertFalse(result.findings.isEmpty)
        XCTAssertFalse(result.recommendations.isEmpty)
    }

    func testMockAnalyzerPropagatesError() async {
        let analyzer = MockSkinAnalyzer(error: .imageProcessingFailed)
        let image = Self.solidColorImage(width: 8, height: 8, red: 0, green: 0, blue: 0)
        do {
            _ = try await analyzer.analyze(image)
            XCTFail("Expected the configured error to be thrown.")
        } catch let error as SkinAnalysisError {
            XCTAssertEqual(error, .imageProcessingFailed)
        } catch {
            XCTFail("Unexpected error: \(error)")
        }
    }

    func testSampleResultOverallConfidenceInRange() {
        let confidence = AnalysisResult.sample.overallConfidence
        XCTAssertGreaterThan(confidence, 0)
        XCTAssertLessThanOrEqual(confidence, 1)
    }

    // MARK: - Helpers

    static func solidColorImage(width: Int, height: Int,
                                red: UInt8, green: UInt8, blue: UInt8) -> CGImage {
        let bytesPerRow = width * 4
        var data = [UInt8](repeating: 0, count: width * height * 4)
        for pixel in stride(from: 0, to: data.count, by: 4) {
            data[pixel] = red
            data[pixel + 1] = green
            data[pixel + 2] = blue
            data[pixel + 3] = 255
        }
        let colorSpace = CGColorSpaceCreateDeviceRGB()
        // Build the context and the image inside the closure — the buffer
        // pointer is only valid for the closure's duration.
        let image = data.withUnsafeMutableBytes { buffer -> CGImage? in
            guard let context = CGContext(
                data: buffer.baseAddress,
                width: width,
                height: height,
                bitsPerComponent: 8,
                bytesPerRow: bytesPerRow,
                space: colorSpace,
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
            ) else { return nil }
            return context.makeImage()
        }
        return image!
    }
}
