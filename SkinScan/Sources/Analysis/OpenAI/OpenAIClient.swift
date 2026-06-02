import Foundation

/// A minimal client for the OpenAI Chat Completions API with image (vision)
/// input. It sends a system + user prompt plus one image and asks for a JSON
/// object back.
///
/// Security note: this talks to OpenAI directly using a key on the device.
/// That's fine for development and personal use, but for a shipping app you
/// should proxy requests through your own backend so the key never lives in the
/// client. `OpenAIClient` is deliberately tiny so it's easy to repoint at a
/// proxy `baseURL`.
struct OpenAIClient {
    var apiKey: String
    var model: String
    var baseURL: URL
    var urlSession: URLSession

    init(apiKey: String,
         model: String = "gpt-4o-mini",
         baseURL: URL = URL(string: "https://api.openai.com/v1/chat/completions")!,
         urlSession: URLSession = .shared) {
        self.apiKey = apiKey
        self.model = model
        self.baseURL = baseURL
        self.urlSession = urlSession
    }

    /// Send the prompts + image and return the assistant's message content,
    /// which the caller expects to be a JSON string.
    func completeJSON(systemPrompt: String,
                      userPrompt: String,
                      jpegImageData: Data) async throws -> String {
        var request = URLRequest(url: baseURL)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.timeoutInterval = 60

        let dataURL = "data:image/jpeg;base64,\(jpegImageData.base64EncodedString())"
        let payload = ChatRequest(
            model: model,
            messages: [
                ChatRequest.Message(role: "system", content: [.text(systemPrompt)]),
                ChatRequest.Message(role: "user", content: [
                    .text(userPrompt),
                    .imageURL(dataURL)
                ])
            ],
            responseFormat: ChatRequest.ResponseFormat(type: "json_object"),
            temperature: 0.2,
            maxTokens: 800
        )
        request.httpBody = try JSONEncoder().encode(payload)

        let (data, response): (Data, URLResponse)
        do {
            (data, response) = try await urlSession.data(for: request)
        } catch {
            throw SkinAnalysisError.requestFailed(error.localizedDescription)
        }

        guard let http = response as? HTTPURLResponse else {
            throw SkinAnalysisError.invalidResponse
        }
        guard (200..<300).contains(http.statusCode) else {
            throw SkinAnalysisError.requestFailed(
                Self.apiErrorMessage(from: data) ?? "HTTP \(http.statusCode)"
            )
        }

        let decoded: ChatResponse
        do {
            decoded = try JSONDecoder().decode(ChatResponse.self, from: data)
        } catch {
            throw SkinAnalysisError.invalidResponse
        }
        guard let content = decoded.choices.first?.message.content, !content.isEmpty else {
            throw SkinAnalysisError.invalidResponse
        }
        return content
    }

    private static func apiErrorMessage(from data: Data) -> String? {
        struct APIError: Decodable {
            struct Detail: Decodable { let message: String }
            let error: Detail
        }
        return try? JSONDecoder().decode(APIError.self, from: data).error.message
    }
}

// MARK: - Wire types

/// Request body for `POST /v1/chat/completions`.
private struct ChatRequest: Encodable {
    let model: String
    let messages: [Message]
    let responseFormat: ResponseFormat
    let temperature: Double
    let maxTokens: Int

    enum CodingKeys: String, CodingKey {
        case model, messages, temperature
        case responseFormat = "response_format"
        case maxTokens = "max_tokens"
    }

    struct ResponseFormat: Encodable {
        let type: String
    }

    struct Message: Encodable {
        let role: String
        let content: [ContentPart]
    }

    /// A single piece of message content — either text or an image URL.
    enum ContentPart: Encodable {
        case text(String)
        case imageURL(String)

        private enum CodingKeys: String, CodingKey {
            case type, text
            case imageURL = "image_url"
        }

        private struct ImageURL: Encodable {
            let url: String
            let detail: String
        }

        func encode(to encoder: Encoder) throws {
            var container = encoder.container(keyedBy: CodingKeys.self)
            switch self {
            case .text(let value):
                try container.encode("text", forKey: .type)
                try container.encode(value, forKey: .text)
            case .imageURL(let url):
                try container.encode("image_url", forKey: .type)
                try container.encode(ImageURL(url: url, detail: "low"), forKey: .imageURL)
            }
        }
    }
}

/// The subset of the response we care about.
private struct ChatResponse: Decodable {
    struct Choice: Decodable {
        struct Message: Decodable { let content: String }
        let message: Message
    }
    let choices: [Choice]
}
