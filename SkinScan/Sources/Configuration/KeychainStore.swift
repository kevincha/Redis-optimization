import Foundation
import Security

/// A tiny wrapper over the iOS Keychain for storing small secrets (the OpenAI
/// API key). Values are stored as generic passwords scoped to `service`.
struct KeychainStore {
    let service: String

    init(service: String = "com.kevincha.skinscan.secrets") {
        self.service = service
    }

    /// Read a stored string, or nil if absent.
    func string(for account: String) -> String? {
        guard let data = readData(for: account) else { return nil }
        return String(data: data, encoding: .utf8)
    }

    /// Store a string. Passing nil or an empty string removes any existing value.
    func set(_ value: String?, for account: String) {
        guard let value, !value.isEmpty else {
            remove(account)
            return
        }
        let data = Data(value.utf8)
        if readData(for: account) != nil {
            let attributes: [String: Any] = [kSecValueData as String: data]
            SecItemUpdate(baseQuery(account) as CFDictionary, attributes as CFDictionary)
        } else {
            var query = baseQuery(account)
            query[kSecValueData as String] = data
            SecItemAdd(query as CFDictionary, nil)
        }
    }

    /// Remove any value for the account.
    func remove(_ account: String) {
        SecItemDelete(baseQuery(account) as CFDictionary)
    }

    // MARK: - Private

    private func readData(for account: String) -> Data? {
        var query = baseQuery(account)
        query[kSecReturnData as String] = true
        query[kSecMatchLimit as String] = kSecMatchLimitOne

        var result: AnyObject?
        guard SecItemCopyMatching(query as CFDictionary, &result) == errSecSuccess else {
            return nil
        }
        return result as? Data
    }

    private func baseQuery(_ account: String) -> [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]
    }
}
