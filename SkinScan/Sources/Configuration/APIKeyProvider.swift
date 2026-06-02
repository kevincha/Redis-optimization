import Foundation

/// Supplies the OpenAI API key to the analyzer. Abstracted so tests can inject
/// a stub.
protocol APIKeyProviding {
    func currentKey() -> String?
}

/// Resolves the key in priority order:
/// 1. A key the user pasted in Settings (stored in the Keychain).
/// 2. An `OPENAI_API_KEY` baked into Info.plist at build time (optional — see
///    `Config/Secrets.example.xcconfig` and the README).
///
/// Returns nil if neither is set, so the UI can prompt the user.
struct DefaultAPIKeyProvider: APIKeyProviding {
    static let keychainService = "com.kevincha.skinscan.openai"
    static let keychainAccount = "openai_api_key"
    static let infoPlistKey = "OPENAI_API_KEY"

    var keychain: KeychainStore = KeychainStore(service: keychainService)
    var bundle: Bundle = .main

    func currentKey() -> String? {
        if let override = keychain.string(for: Self.keychainAccount),
           !override.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return override
        }
        if let baked = bundle.object(forInfoDictionaryKey: Self.infoPlistKey) as? String {
            let trimmed = baked.trimmingCharacters(in: .whitespacesAndNewlines)
            // Ignore an empty value or an unexpanded build-setting placeholder.
            if !trimmed.isEmpty, trimmed != "$(OPENAI_API_KEY)" {
                return trimmed
            }
        }
        return nil
    }
}
