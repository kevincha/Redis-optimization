import CoreGraphics
import Foundation
import UIKit

/// Recognition backend that uses OpenAI's multimodal (vision) model.
///
/// Flow:
/// 1. Resolve the API key (Keychain override → Info.plist). If none, throw
///    `.missingAPIKey`.
/// 2. Downscale + JPEG-encode the photo (smaller = faster, cheaper, and less
///    data leaving the device).
/// 3. Ask the model to return a strict JSON object describing visible,
///    non-medical skin characteristics.
/// 4. Map that JSON onto the app's models, then derive product types with the
///    deterministic `RecommendationEngine` (so the suggestion text stays free of
///    medical/prescription language regardless of what the model says).
struct OpenAISkinAnalyzer: SkinAnalyzing {
    let apiKeyProvider: APIKeyProviding
    var model: String
    var urlSession: URLSession

    init(apiKeyProvider: APIKeyProviding,
         model: String = "gpt-4o-mini",
         urlSession: URLSession = .shared) {
        self.apiKeyProvider = apiKeyProvider
        self.model = model
        self.urlSession = urlSession
    }

    func analyze(_ image: CGImage) async throws -> AnalysisResult {
        guard let key = apiKeyProvider.currentKey(), !key.isEmpty else {
            throw SkinAnalysisError.missingAPIKey
        }
        guard let jpeg = Self.jpegData(from: image, maxDimension: 768) else {
            throw SkinAnalysisError.imageProcessingFailed
        }

        let client = OpenAIClient(apiKey: key, model: model, urlSession: urlSession)
        let content = try await client.completeJSON(
            systemPrompt: Self.systemPrompt,
            userPrompt: Self.userPrompt,
            jpegImageData: jpeg
        )

        let payload = try Self.decodePayload(from: content)
        guard payload.faceDetected else {
            throw SkinAnalysisError.noFaceDetected
        }

        var findings = payload.mappedFindings()
        if findings.isEmpty {
            findings = [SkinFinding(condition: .clear, confidence: 0.6, region: .overall)]
        }
        findings.sort { $0.confidence > $1.confidence }

        let recommendations = RecommendationEngine.recommendations(for: findings)
        return AnalysisResult(findings: findings, recommendations: recommendations)
    }

    // MARK: - Parsing (pure & testable)

    /// Decode the assistant's JSON content string into a payload.
    static func decodePayload(from content: String) throws -> SkinAnalysisPayload {
        guard let data = content.data(using: .utf8) else {
            throw SkinAnalysisError.invalidResponse
        }
        do {
            return try JSONDecoder().decode(SkinAnalysisPayload.self, from: data)
        } catch {
            throw SkinAnalysisError.invalidResponse
        }
    }

    // MARK: - Image encoding

    static func jpegData(from cgImage: CGImage, maxDimension: CGFloat) -> Data? {
        let image = UIImage(cgImage: cgImage)
        let longest = max(image.size.width, image.size.height)
        guard longest > 0 else { return nil }

        let scale = longest > maxDimension ? maxDimension / longest : 1
        let target = CGSize(width: image.size.width * scale,
                            height: image.size.height * scale)

        let format = UIGraphicsImageRendererFormat.default()
        format.scale = 1
        let renderer = UIGraphicsImageRenderer(size: target, format: format)
        let resized = renderer.image { _ in
            image.draw(in: CGRect(origin: .zero, size: target))
        }
        return resized.jpegData(compressionQuality: 0.8)
    }

    // MARK: - Prompts

    static let systemPrompt = """
    You are a careful, NON-MEDICAL skincare assistant inside an educational app. \
    You look at a single selfie and describe only general, visible skin \
    characteristics in plain language. You never diagnose diseases or medical \
    conditions, never name medical conditions, never claim certainty, and never \
    give medical advice. If you are unsure, prefer fewer, lower-confidence \
    findings. Respond with JSON only — no prose, no markdown.
    """

    static let userPrompt = """
    Look at the attached photo and respond with ONLY a JSON object of this shape:

    {
      "face_detected": boolean,
      "findings": [
        {
          "condition": one of ["acne","oiliness","dryness","redness","dark_spots","clear"],
          "confidence": number between 0 and 1,
          "region": one of ["overall","t_zone","cheeks","forehead","chin"],
          "observations": [1-2 short, plain-language, non-medical sentences]
        }
      ]
    }

    Rules:
    - If no human face is clearly visible, set "face_detected" to false and "findings" to [].
    - Only use the allowed "condition" and "region" values above.
    - Use "clear" when the skin looks balanced/even.
    - Keep observations descriptive (what is visible), never diagnostic.
    - Output the JSON object only, with no surrounding text.
    """
}

/// The structured JSON we ask the model to return.
struct SkinAnalysisPayload: Decodable {
    let faceDetected: Bool
    let findings: [Finding]

    struct Finding: Decodable {
        let condition: String
        let confidence: Double
        let region: String?
        let observations: [String]?
    }

    enum CodingKeys: String, CodingKey {
        case faceDetected = "face_detected"
        case findings
    }

    /// Map the raw payload onto the app's `SkinFinding`s, dropping any finding
    /// whose condition isn't one we recognize.
    func mappedFindings() -> [SkinFinding] {
        findings.compactMap { raw in
            guard let condition = SkinCondition(apiKey: raw.condition) else { return nil }
            let region = raw.region.flatMap(FaceRegion.init(apiKey:)) ?? .overall
            return SkinFinding(
                condition: condition,
                confidence: raw.confidence,
                region: region,
                customObservations: raw.observations
            )
        }
    }
}
